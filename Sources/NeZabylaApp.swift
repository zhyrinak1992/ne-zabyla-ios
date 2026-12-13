import SwiftUI
import UserNotifications
import UIKit
import CoreText
import EventKit

@MainActor final class ReminderStore: ObservableObject {
    static let shared = ReminderStore()
    @Published private(set) var reminders: [Reminder] = []
    @Published private(set) var notebook = ThoughtNotebook()
    private var notebookReadable = true
    private var remindersReadable = true
    private let legacyMirrorMapKey = "nativeReminders.mirrors.v1"
    private struct LegacyMirrorLink: Codable {
        let itemID: String
        let due: Date
        let fire: Date
    }
    private var legacyCleanupAttempted = false
    @Published private(set) var legacyCleanupNotice: String? = nil

    // Migration only. Never request permission, create mirrors, or import
    // external changes. Delete exclusively previously linked, tagged copies.
    private func cleanLegacyMirrorsOnce() {
        guard !legacyCleanupAttempted, remindersReadable else { return }
        legacyCleanupAttempted = true
        guard let data = UserDefaults.standard.data(forKey: legacyMirrorMapKey) else { return }
        guard var links = try? JSONDecoder().decode([String:LegacyMirrorLink].self, from: data) else {
            legacyCleanupNotice = "Старые системные копии не удалось определить. При необходимости удали их вручную."
            return
        }
        if links.isEmpty {
            UserDefaults.standard.removeObject(forKey: legacyMirrorMapKey)
            return
        }
        let status = EKEventStore.authorizationStatus(for: .reminder)
        let authorized: Bool
        if #available(iOS 17.0, *) { authorized = status == .fullAccess }
        else { authorized = status == .authorized }
        guard authorized else {
            legacyCleanupNotice = "Если остались копии в системных «Напоминаниях», удали только их вручную. Новый доступ не запрашивается."
            return
        }
        let eventStore = EKEventStore()
        for (raw, link) in Array(links) {
            guard let id = UUID(uuidString: raw),
                  let marker = URL(string: "nezabyla-mirror://occurrence/" + id.uuidString + "/" + String(Int(link.due.timeIntervalSince1970.rounded()))),
                  let item = eventStore.calendarItem(withIdentifier: link.itemID) as? EKReminder,
                  item.url == marker else { continue }
            do {
                try eventStore.remove(item, commit: true)
                links.removeValue(forKey: raw)
                if let encoded = try? JSONEncoder().encode(links) {
                    UserDefaults.standard.set(encoded, forKey: legacyMirrorMapKey)
                }
            } catch { continue }
        }
        if links.isEmpty {
            UserDefaults.standard.removeObject(forKey: legacyMirrorMapKey)
        } else {
            legacyCleanupNotice = "Некоторые старые системные копии не удалось подтвердить или удалить. При необходимости удали их вручную."
        }
    }
    @Published var warning: String? = nil
    @Published private(set) var allTimeSensitive = UserDefaults.standard.object(forKey: "notifications.allTimeSensitive") as? Bool ?? true
    @Published private(set) var timeSensitivePermission: UNNotificationSetting = .notSupported
    @Published private(set) var urgencyTestResult: String? = nil
    var urgencyPermissionDescription: String {
        switch timeSensitivePermission {
        case .enabled: return "iOS: неотложные уведомления разрешены."
        case .disabled: return "iOS: неотложные уведомления выключены. Проверь настройки уведомлений iPhone."
        case .notSupported: return "iOS: неотложный режим недоступен. Возможно, право не сохранено при подписании через AltStore."
        @unknown default: return "iOS: неизвестный статус неотложных уведомлений."
        }
    }
    func testUrgency() async {
        await authorizeAndPlan()
        let settings = await center.notificationSettings()
        timeSensitivePermission = settings.timeSensitiveSetting
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional || settings.authorizationStatus == .ephemeral else {
            urgencyTestResult = "Обычные уведомления не разрешены."
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "Не забыла?"
        content.body = "Проверка неотложного уведомления"
        content.sound = notificationSound(tone)
        content.interruptionLevel = .timeSensitive
        content.threadIdentifier = NotificationGrouping.threadID
        do {
            try await center.add(UNNotificationRequest(identifier: testID, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)))
            let pending = await center.pendingNotificationRequests().first { $0.identifier == testID }
            let level = pending?.content.interruptionLevel == .timeSensitive ? "неотложный" : "не подтверждён"
            urgencyTestResult = "Запрос принят. Уровень в очереди: " + level + ". Заблокируй iPhone. Проверь системную отметку через 10 секунд."
        } catch {
            urgencyTestResult = "iOS отклонила тест: " + error.localizedDescription
        }
    }
    func setAllTimeSensitive(_ enabled: Bool) {
        guard enabled != allTimeSensitive else { return }
        allTimeSensitive = enabled
        UserDefaults.standard.set(enabled, forKey: "notifications.allTimeSensitive")
        dirty = true
        Task { await authorizeAndPlan() }
    }
    @Published private(set) var tone: NoticeTone = .selected
    @Published private(set) var character: ReminderCharacter = .selected
    func selectCharacter(_ choice: ReminderCharacter) {
        guard choice != character else { return }
        choice.persist()
        character = choice
        dirty = true
        Task { await replan() }
    }
    @Published private(set) var soundPermission: UNNotificationSetting = .notSupported
    private let testID = "nezabyla.sound-test"
    private let hourlyRefreshID = "nezabyla.hourly-stack-refresh"
    @Published private(set) var hourlyStackRefresh = UserDefaults.standard.object(forKey: "notifications.hourlyStackRefresh") as? Bool ?? true
    func setHourlyStackRefresh(_ enabled: Bool) {
        guard enabled != hourlyStackRefresh else { return }
        hourlyStackRefresh = enabled
        UserDefaults.standard.set(enabled, forKey: "notifications.hourlyStackRefresh")
        dirty = true
        if !enabled {
            center.removePendingNotificationRequests(withIdentifiers: [hourlyRefreshID])
            center.removeDeliveredNotifications(withIdentifiers: [hourlyRefreshID])
        }
        Task { await replan() }
    }
    // A single independent repeating request, never a copy of a real task.
    // Keep an unchanged trigger so reopening the app does not restart the half-hour interval.
    private func reconcileHourlyRefresh(_ existing: [UNNotificationRequest]) async {
        guard hourlyStackRefresh else {
            center.removePendingNotificationRequests(withIdentifiers: [hourlyRefreshID])
            center.removeDeliveredNotifications(withIdentifiers: [hourlyRefreshID])
            return
        }
        if let old = existing.first(where: { $0.identifier == hourlyRefreshID }),
           let trigger = old.trigger as? UNTimeIntervalNotificationTrigger,
           trigger.repeats, trigger.timeInterval == 1800,
           old.content.sound == nil,
           old.content.threadIdentifier == NotificationGrouping.threadID,
           old.content.interruptionLevel == .active { return }
        let content = UNMutableNotificationContent()
        content.title = "Не забыла?"
        content.body = "Твои напоминания здесь."
        content.sound = nil
        content.interruptionLevel = .active
        content.threadIdentifier = NotificationGrouping.threadID
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1800, repeats: true)
        do {
            try await center.add(UNNotificationRequest(identifier: hourlyRefreshID, content: content, trigger: trigger))
        } catch {
            warning = "Не удалось настроить тихое обновление: " + error.localizedDescription
        }
        // The switch may have changed while add() was suspended.
        if !hourlyStackRefresh {
            center.removePendingNotificationRequests(withIdentifiers: [hourlyRefreshID])
            center.removeDeliveredNotifications(withIdentifiers: [hourlyRefreshID])
        }
    }
    func selectTone(_ choice: NoticeTone) {
        choice.persist()
        tone = choice
        dirty = true
        center.removePendingNotificationRequests(withIdentifiers: [testID])
        Task { await authorizeAndPlan() }
    }
    func refreshSoundPermission() async {
        soundPermission = await center.notificationSettings().soundSetting
    }
    private func notificationSound(_ choice: NoticeTone) -> UNNotificationSound? {
        if choice == .system { return .default }
        return choice.filename.map { UNNotificationSound(named: UNNotificationSoundName(rawValue: $0)) }
    }
    func testSound() async throws {
        await authorizeAndPlan()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional || settings.authorizationStatus == .ephemeral else {
            throw NSError(domain: "NeZabyla", code: 1, userInfo: [NSLocalizedDescriptionKey: "Разреши уведомления в настройках iPhone."])
        }
        guard tone == .silent || settings.soundSetting == .enabled else {
            throw NSError(domain: "NeZabyla", code: 2, userInfo: [NSLocalizedDescriptionKey: "Включи «Звуки» в настройках уведомлений iPhone."])
        }
        let content = UNMutableNotificationContent()
        content.title = "Не забыла?"
        content.body = "Проверка уведомления"
        content.sound = notificationSound(tone)
        try await center.add(UNNotificationRequest(identifier: testID, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }
    @Published private(set) var scheduledCount: Int? = nil
    @Published private(set) var lastScheduled: Date? = nil
    private let center = UNUserNotificationCenter.current()
    private var planning = false
    private var dirty = false
    private let file = "reminders.v1"
    private var phraseRotation = PhraseRotation.load()
    private init() {
        if let data = UserDefaults.standard.data(forKey: file) {
            do {
                reminders = try JSONDecoder().decode([Reminder].self, from: data)
                var migrated = false
                for i in reminders.indices {
                    if reminders[i].retireNativeMirror() { migrated = true }
                }
                if migrated { save() }
            }
            catch { remindersReadable = false; warning = "Не удалось прочитать сохранённые напоминания." }
        }
        if let data = UserDefaults.standard.data(forKey: ThoughtNotebook.preferenceKey) {
            do { notebook = try JSONDecoder().decode(ThoughtNotebook.self, from: data) }
            catch { notebookReadable = false }
        }
    }
    private func persistNotebook(_ next: ThoughtNotebook) -> Bool {
        guard notebookReadable, let data = try? JSONEncoder().encode(next) else { return false }
        UserDefaults.standard.set(data, forKey: ThoughtNotebook.preferenceKey)
        notebook = next
        return true
    }
    var notebookAvailable: Bool { notebookReadable }
    func saveThought(_ note: Thought) -> Bool {
        var next = notebook
        guard next.upsert(note) else { return false }
        return persistNotebook(next)
    }
    func removeThought(_ id: UUID) -> Bool {
        var next = notebook
        next.remove(id)
        return persistNotebook(next)
    }
    func convertThought(_ id: UUID, to reminder: Reminder) -> Bool {
        guard notebookReadable, notebook.notes.contains(where: { $0.id == id }),
              reminder.id == id, !reminder.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              reminder.start > Date(),
              !reminders.contains(where: { $0.id == id }) else { return false }
        var nextNotebook = notebook
        nextNotebook.remove(id)
        let nextReminders = reminders + [reminder]
        // Encode both before writing, persist the reminder first. If interrupted,
        // keeping a note is safer than losing it. A shared ID prevents duplication.
        guard let reminderData = try? JSONEncoder().encode(nextReminders),
              let noteData = try? JSONEncoder().encode(nextNotebook) else { return false }
        UserDefaults.standard.set(reminderData, forKey: file)
        UserDefaults.standard.set(noteData, forKey: ThoughtNotebook.preferenceKey)
        reminders = nextReminders
        notebook = nextNotebook
        dirty = true
        Task { await authorizeAndPlan() }
        return true
    }
    func save() { do { UserDefaults.standard.set(try JSONEncoder().encode(reminders), forKey: file) } catch { warning = "Не удалось сохранить данные." } }
    func upsert(_ r: Reminder) { if let i = reminders.firstIndex(where: { $0.id == r.id }) { reminders[i] = r } else { reminders.append(r) }; save(); Task { await authorizeAndPlan() } }
    func remove(_ id: UUID) {
        reminders.removeAll { $0.id == id }
        save()
        dirty = true
        Task { await clearNotifications(prefix: id.uuidString + "|"); await replan() }
    }
    func archiveReminder(_ id: UUID) {
        guard let i = reminders.firstIndex(where: { $0.id == id }) else { return }
        if reminders[i].visibleCompletions.isEmpty {
            remove(id)
            return
        }
        reminders[i].archive()
        save()
        dirty = true
        Task { await clearNotifications(prefix: id.uuidString + "|"); await replan() }
    }
    func skipReminderOccurrence(_ id: UUID, due: Date) {
        guard let i = reminders.firstIndex(where: { $0.id == id }),
              reminders[i].skipOccurrence(due) else { return }
        let prefix = id.uuidString + "|" + reminders[i].key(due) + "|"
        save()
        dirty = true
        Task { await clearNotifications(prefix: prefix); await replan() }
    }
    private func clearNotifications(prefix: String) async {
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })
        let delivered = await center.deliveredNotifications()
        center.removeDeliveredNotifications(withIdentifiers: delivered.map { $0.request.identifier }.filter { $0.hasPrefix(prefix) })
    }
    func setEnabled(_ id: UUID, _ enabled: Bool) { if let i = reminders.firstIndex(where: { $0.id == id }) { reminders[i].enabled = enabled; save(); Task { await authorizeAndPlan() } } }
    func hideHistory(_ id: UUID, key: String) {
        guard let i = reminders.firstIndex(where: { $0.id == id }), reminders[i].hideCompletion(key) else { return }
        if reminders[i].archived && reminders[i].visibleCompletions.isEmpty { reminders.remove(at: i) }
        save()
    }
    func restoreHistory(_ id: UUID, key: String) async {
        guard let i = reminders.firstIndex(where: { $0.id == id }),
              reminders[i].restoreCompletion(key, now: Date()) else { return }
        save()
        dirty = true
        await replan()
    }
    func authorizeAndPlan() async {
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined || (tone != .silent && settings.soundSetting == .notSupported && settings.authorizationStatus != .denied) {
            do { _ = try await center.requestAuthorization(options: [.alert, .badge, .sound]) }
            catch { warning = error.localizedDescription }
        }
        let status = await center.notificationSettings()
        soundPermission = status.soundSetting
        timeSensitivePermission = status.timeSensitiveSetting
        if status.authorizationStatus == .denied { warning = "Уведомления отключены. Разрешите их в настройках iPhone." }
        else if status.lockScreenSetting == .disabled { warning = "Показ на заблокированном экране выключен в настройках iPhone." }
        else if tone != .silent && status.soundSetting != .enabled { warning = "Звук уведомлений отключён в настройках iPhone." }
        else { warning = nil }
        await replan()
    }
    func activeDue(_ r: Reminder, now: Date = Date()) -> Date? {
        r.openOccurrences(at: now).last
    }
    func nextDue(_ r: Reminder, now: Date = Date()) -> Date? {
        r.displayedOccurrences(from: now, through: Calendar.current.date(byAdding: .day, value: 366, to: now) ?? now)
            .first { r.completed[r.key($0)] == nil }.map { r.displayDate($0) }
    }
    func mark(_ id: UUID, due: Date, snooze: Bool, sourceFire: Date? = nil, deferChoice: DeferChoice? = nil, snoozeChoice: SnoozeChoice = .ten) async {
        guard let i = reminders.firstIndex(where: { $0.id == id }) else { return }
        let now = Date(), key = reminders[i].key(due)
        if let deferChoice {
            guard reminders[i].deferOccurrence(due: due, now: now, choice: deferChoice, sourceFire: sourceFire) else { return }
        } else {
            guard reminders[i].applyAction(due: due, now: now, snooze: snooze, sourceFire: sourceFire, snoozeChoice: snoozeChoice) else { return }
        }
        save()
        // Invalidate any in-flight reconciliation before the next suspension.
        dirty = true
        await replan()
        let prefix = "\(id.uuidString)|\(key)|"
        let delivered = await center.deliveredNotifications()
        center.removeDeliveredNotifications(withIdentifiers: delivered.filter { $0.date <= now && $0.request.identifier.hasPrefix(prefix) }.map { $0.request.identifier })
    }
    // iOS does not wake the app for arbitrary local notifications in the background.
    // Cleanup is intentionally limited to delivered items when the app can execute.
    func cleanDeliveredDuplicates(incoming: UNNotification? = nil) async {
        let delivered = await center.deliveredNotifications()
        var byID = Dictionary(uniqueKeysWithValues: delivered.map { ($0.request.identifier, $0) })
        if let incoming { byID[incoming.request.identifier] = incoming }
        let stamps = byID.values.compactMap { notice -> DeliveredNoticeStamp? in
            let info = notice.request.content.userInfo
            guard let raw = info["reminder"] as? String, let id = UUID(uuidString: raw),
                  let due = info["due"] as? Double else { return nil }
            return DeliveredNoticeStamp(identifier: notice.request.identifier, reminderID: id,
                                        occurrence: Date(timeIntervalSince1970: due), deliveredAt: notice.date)
        }
        let older = NotificationGrouping.olderDuplicates(stamps).filter { $0 != incoming?.request.identifier }
        if !older.isEmpty { center.removeDeliveredNotifications(withIdentifiers: older) }
    }
    func replan() async {
        dirty = true
        if planning { return }
        planning = true
        defer { planning = false }
        cleanLegacyMirrorsOnce()
        while dirty {
            dirty = false
            let snapshot = reminders
            let tone = self.tone
            let character = self.character
            let urgent = allTimeSensitive
            let plan = Planner.plan(snapshot, now: Date())
            let existing = await center.pendingNotificationRequests()
            if dirty { continue }
            let previousRotation = phraseRotation
            let variants = phraseRotation.prepare(plan, reminders: snapshot, character: character)
            if phraseRotation != previousRotation { phraseRotation.persist() }
            let wanted = Set(plan.map(\.id))
            let byID = Dictionary(uniqueKeysWithValues: existing.map { ($0.identifier, $0) })
            center.removePendingNotificationRequests(withIdentifiers: existing.map(\.identifier).filter { $0 != testID && $0 != hourlyRefreshID && !wanted.contains($0) })
            // Keep unchanged pending requests; do not reset their countdown.
            for n in plan {
                if dirty { break }
                guard let r = snapshot.first(where: { $0.id == n.reminderID }) else { continue }
                let delay = n.fire.timeIntervalSinceNow
                guard delay > 0 else { continue }
                let content = UNMutableNotificationContent()
                content.title = "Не забыла?"
                content.sound = notificationSound(tone)
                content.interruptionLevel = urgent ? .timeSensitive : .active
                content.body = r.body(at: n.index, character: character, variant: variants[n.id])
                if !r.medication && r.rule != .once {
                    content.subtitle = r.displayDate(n.occurrence).formatted(date: .abbreviated, time: .shortened)
                }
                content.categoryIdentifier = r.medication ? "MED" : "TASK"
                content.threadIdentifier = NotificationGrouping.threadID
                content.userInfo = ["reminder": r.id.uuidString, "due": n.occurrence.timeIntervalSince1970, "fire": n.fire.timeIntervalSince1970, "tone": tone.rawValue]
                if let old = byID[n.id], old.content.title == content.title,
                   old.content.body == content.body, old.content.subtitle == content.subtitle,
                   old.content.categoryIdentifier == content.categoryIdentifier,
                   old.content.threadIdentifier == content.threadIdentifier,
                   old.content.interruptionLevel == content.interruptionLevel,
                   old.content.userInfo["fire"] as? Double == n.fire.timeIntervalSince1970,
                   (old.content.userInfo["tone"] as? String ?? "silent") == tone.rawValue,
                   let fire = (old.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate(), abs(fire.timeIntervalSince(n.fire)) < 2 { continue }
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, delay), repeats: false)
                do { try await center.add(UNNotificationRequest(identifier: n.id, content: content, trigger: trigger)) }
                catch {
                    // A signing profile may not support Time Sensitive.
                    // Preserve delivery using an ordinary local notification.
                    if urgent {
                        content.interruptionLevel = .active
                        do {
                            try await center.add(UNNotificationRequest(identifier: n.id, content: content, trigger: trigger))
                            warning = "Неотложный режим недоступен. Обычные уведомления сохранены."
                        } catch { warning = "Не удалось запланировать уведомление: \(error.localizedDescription)" }
                    } else { warning = "Не удалось запланировать уведомление: \(error.localizedDescription)" }
                }
                if dirty { break }
            }
            if dirty { continue }
            await reconcileHourlyRefresh(existing)
            if dirty { continue }
            let pending = await center.pendingNotificationRequests()
            if dirty { continue }
            let reminderRequests = pending.filter { $0.identifier != testID && $0.identifier != hourlyRefreshID }
            scheduledCount = reminderRequests.count
            lastScheduled = reminderRequests.compactMap { ($0.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate() }.max()
            await cleanDeliveredDuplicates()
        }
    }
}
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Register packaged OFL fonts before SwiftUI renders any saved choice.
        for name in ["MarckScript-Regular", "Pacifico-Regular", "Neucha"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let done = UNNotificationAction(identifier: "DONE", title: "Готово", options: [])
        let taken = UNNotificationAction(identifier: "DONE", title: "Приняла", options: [])
        func shortActions(medication: Bool) -> [UNNotificationAction] {
            SnoozeChoice.choices(medication: medication).map {
                UNNotificationAction(identifier: $0.rawValue, title: $0.title, options: [])
            }
        }
        let calendarActions = [DeferChoice.evening, .tomorrowMorning, .tomorrow].map {
            UNNotificationAction(identifier: $0.rawValue, title: $0.title, options: [])
        }
        center.setNotificationCategories([
            UNNotificationCategory(identifier: "TASK", actions: [done] + shortActions(medication: false) + calendarActions, intentIdentifiers: [], options: []),
            UNNotificationCategory(identifier: "MED", actions: [taken] + shortActions(medication: true), intentIdentifiers: [], options: [])
        ])
        return true
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        await ReminderStore.shared.cleanDeliveredDuplicates(incoming: notification)
        return notification.request.content.sound == nil ? [.banner, .list] : [.banner, .list, .sound]
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let deferChoice = DeferChoice(rawValue: response.actionIdentifier)
        let snoozeChoice = SnoozeChoice(rawValue: response.actionIdentifier)
        guard (response.actionIdentifier == "DONE" || snoozeChoice != nil || deferChoice != nil), let raw = response.notification.request.content.userInfo["reminder"] as? String, let id = UUID(uuidString: raw), let time = response.notification.request.content.userInfo["due"] as? Double else { return }
        let fire = (response.notification.request.content.userInfo["fire"] as? Double)
            ?? response.notification.request.identifier.split(separator: "|").last.flatMap { Double($0) }
        await ReminderStore.shared.mark(id, due: Date(timeIntervalSince1970: time), snooze: snoozeChoice != nil, sourceFire: fire.map { Date(timeIntervalSince1970: $0) }, deferChoice: deferChoice, snoozeChoice: snoozeChoice ?? .ten)
    }
}
@main struct NeZabylaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var store = ReminderStore.shared
    @Environment(\.scenePhase) private var phase
    @State private var showSplash = true
    var body: some Scene {
        WindowGroup {
            ZStack {
                HomeView()
                    .allowsHitTesting(!showSplash)
                    .accessibilityHidden(showSplash)
                if showSplash {
                    BrandedSplashView()
                        .zIndex(1)
                        .transition(.opacity)
                }
            }
                .environmentObject(store)
                .environment(\.locale, Locale(identifier: "ru_RU"))
                .preferredColorScheme(.light)
                .task(id: phase) {
                    guard phase == .active, showSplash else { return }
                    do { try await Task.sleep(nanoseconds: 5_000_000_000) } catch { return }
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeOut(duration: 0.25)) { showSplash = false }
                }
                .task(id: phase) {
                    guard phase == .active else { return }
                    await store.authorizeAndPlan()
                    while !Task.isCancelled {
                        do { try await Task.sleep(nanoseconds: 300_000_000_000) } catch { break }
                        guard !Task.isCancelled else { break }
                        await store.replan()
                    }
                }
        }
    }
}
