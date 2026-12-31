import SwiftUI
import UserNotifications
import UIKit
import CoreText
import EventKit

@MainActor final class ReminderStore: ObservableObject {
    static let shared = ReminderStore()
    @Published private(set) var reminders: [Reminder] = []
    @Published private(set) var notebook = ThoughtNotebook()
    @Published private(set) var shopping = ShoppingList()
    @Published private(set) var shoppingAvailable = true
    @Published private(set) var notificationNavigation: NotificationNavigationRequest?
    func openNotification(_ destination: NotificationDestination) {
        notificationNavigation = NotificationNavigationRequest(destination: destination)
    }
    func consumeNotification(_ request: NotificationNavigationRequest) {
        if notificationNavigation?.id == request.id { notificationNavigation = nil }
    }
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
    private let hourlyRefreshID = StackRefreshMode.requestID
    private var personalSummaryIDs: [String] { StackRefreshMode.requestIDs }
    @Published private(set) var personalSummaryInterval = SummaryInterval.load(SummaryInterval.personalKey)
    @Published private(set) var workSummaryInterval = SummaryInterval.load(SummaryInterval.workKey)
    @Published private(set) var compactNotices = UserDefaults.standard.object(forKey: "notifications.compactNotices") as? Bool ?? true
    @Published private(set) var separateTasks = UserDefaults.standard.object(forKey: "notifications.separateTasks") as? Bool ?? true
    func setCompactNotices(_ enabled: Bool) {
        guard compactNotices != enabled else { return }
        compactNotices = enabled
        UserDefaults.standard.set(enabled, forKey: "notifications.compactNotices")
        dirty = true
        Task { await replan() }
    }
    func setSeparateTasks(_ enabled: Bool) {
        guard separateTasks != enabled else { return }
        separateTasks = enabled
        UserDefaults.standard.set(enabled, forKey: "notifications.separateTasks")
        dirty = true
        Task { await replan() }
    }
    func setPersonalSummaryInterval(_ choice: SummaryInterval) {
        guard choice != personalSummaryInterval else { return }
        personalSummaryInterval = choice
        UserDefaults.standard.set(choice.rawValue, forKey: SummaryInterval.personalKey)
        dirty = true
        Task { await replan() }
    }
    func setWorkSummaryInterval(_ choice: SummaryInterval) {
        guard choice != workSummaryInterval else { return }
        workSummaryInterval = choice
        UserDefaults.standard.set(choice.rawValue, forKey: SummaryInterval.workKey)
        cancelWorkSummary()
        dirty = true
        Task { await replan() }
    }
    func personalSummaryIsActionable() -> Bool {
        hourlyStackRefresh && remindersReadable &&
        !StackRefreshMode.openTitles(reminders, now: Date()).isEmpty
    }
    func isPersonalSummary(_ id: String) -> Bool { personalSummaryIDs.contains(id) }
    @Published private(set) var hourlyStackRefresh = UserDefaults.standard.object(forKey: "notifications.hourlyStackRefresh") as? Bool ?? true
    func setHourlyStackRefresh(_ enabled: Bool) {
        guard enabled != hourlyStackRefresh else { return }
        hourlyStackRefresh = enabled
        UserDefaults.standard.set(enabled, forKey: "notifications.hourlyStackRefresh")
        dirty = true
        if !enabled {
            center.removePendingNotificationRequests(withIdentifiers: personalSummaryIDs)
            center.removeDeliveredNotifications(withIdentifiers: personalSummaryIDs)
        }
        Task { await replan() }
    }
    // Repeat while the app knows tasks are open. If the next task is still
    // future, reserve a short series of quiet follow-ups: iOS does not wake
    // a suspended app merely because a local alert was delivered.
    private func reconcileHourlyRefresh(_ existing: [UNNotificationRequest], plan: [PlannedNotice]) async {
        let now = Date()
        let interval = personalSummaryInterval.seconds
        let nextFire = plan.first(where: { $0.fire > now })?.fire
        let mode = StackRefreshMode.resolve(reminders, enabled: hourlyStackRefresh && remindersReadable, now: now, nextFire: nextFire, interval: interval)
        let summaryThread = separateTasks ? StackRefreshMode.threadID : NotificationGrouping.threadID
        func content(at date: Date) -> UNMutableNotificationContent {
            let titles = StackRefreshMode.openTitles(reminders, now: date)
            let value = UNMutableNotificationContent()
            value.title = titles.isEmpty ? "Личные дела" : "Осталось дел: \(titles.count)"
            value.body = titles.isEmpty ? "Проверь напоминания." :
                titles.prefix(5).map { "○ " + $0 }.joined(separator: "\n") +
                (titles.count > 5 ? "\nИ ещё \(titles.count - 5)" : "")
            value.sound = nil
            value.interruptionLevel = .active
            value.threadIdentifier = summaryThread
            return value
        }
        var wanted: [(String, Date, Bool)] = []
        switch mode {
        case .off:
            center.removePendingNotificationRequests(withIdentifiers: personalSummaryIDs)
            center.removeDeliveredNotifications(withIdentifiers: personalSummaryIDs)
            return
        case .repeating:
            wanted = [(hourlyRefreshID, now.addingTimeInterval(interval), true)]
        case .waiting(let fire):
            wanted = StackRefreshMode.offlineDates(first: fire, interval: interval).enumerated().map {
                (personalSummaryIDs[$0.offset + 1], $0.element, false)
            }
        }
        let wantedIDs = Set(wanted.map { $0.0 })
        let retired = personalSummaryIDs.filter { !wantedIDs.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: retired)
        center.removeDeliveredNotifications(withIdentifiers: retired)
        for (id, fire, repeats) in wanted {
            if dirty { break }
            let value = content(at: repeats ? now : fire)
            // Do not schedule an empty predicted follow-up.
            if !repeats && StackRefreshMode.openTitles(reminders, now: fire).isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: [id])
                continue
            }
            if let old = existing.first(where: { $0.identifier == id }),
               old.content.title == value.title, old.content.body == value.body,
               old.content.threadIdentifier == value.threadIdentifier,
               old.content.sound == nil, old.content.interruptionLevel == .active,
               let trigger = old.trigger as? UNTimeIntervalNotificationTrigger,
               trigger.repeats == repeats {
                if repeats && trigger.timeInterval == interval { continue }
                if !repeats, let oldFire = trigger.nextTriggerDate(), abs(oldFire.timeIntervalSince(fire)) < 2 { continue }
            }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: repeats ? interval : max(1, fire.timeIntervalSinceNow), repeats: repeats)
            do { try await center.add(UNNotificationRequest(identifier: id, content: value, trigger: trigger)) }
            catch { warning = "Не удалось настроить тихое обновление: " + error.localizedDescription }
        }
        if dirty || !hourlyStackRefresh {
            center.removePendingNotificationRequests(withIdentifiers: personalSummaryIDs)
            center.removeDeliveredNotifications(withIdentifiers: personalSummaryIDs)
        }
    }
    @Published private(set) var workHourlySummary = UserDefaults.standard.object(forKey: "notifications.workHourlySummary") as? Bool ?? true
    func setWorkHourlySummary(_ enabled: Bool) {
        guard enabled != workHourlySummary else { return }
        workHourlySummary = enabled
        UserDefaults.standard.set(enabled, forKey: "notifications.workHourlySummary")
        dirty = true
        if !enabled { cancelWorkSummary() }
        Task { await authorizeAndPlan() }
    }
    private func cancelWorkSummary() {
        center.removePendingNotificationRequests(withIdentifiers: [WorkSummaryMode.requestID])
        center.removeDeliveredNotifications(withIdentifiers: [WorkSummaryMode.requestID])
    }
    func workSummaryIsActionable() -> Bool {
        workHourlySummary && remindersReadable && WorkSummaryMode.hasOpen(reminders, now: Date())
    }
    // Clear an obsolete Work repeat synchronously before any authorization/planning await.
    private func invalidateWorkSummaryIfIdle() {
        dirty = true
        if !workSummaryIsActionable() { cancelWorkSummary() }
    }
    private func reconcileWorkSummary(_ existing: [UNNotificationRequest]) async {
        let now = Date(), id = WorkSummaryMode.requestID
        let enabled = workHourlySummary && remindersReadable
        let mode = WorkSummaryMode.resolve(reminders, enabled: enabled, now: now, repeatInterval: workSummaryInterval.seconds)
        if !enabled || !WorkSummaryMode.hasOpen(reminders, now: now) {
            center.removeDeliveredNotifications(withIdentifiers: [id])
        }
        if mode == .off {
            center.removePendingNotificationRequests(withIdentifiers: [id])
            return
        }
        if let old = existing.first(where: { $0.identifier == id }),
           old.content.title == "Работа", old.content.body == WorkSummaryMode.body,
           old.content.sound == nil, old.content.categoryIdentifier.isEmpty,
           old.content.threadIdentifier == WorkSummaryMode.threadID,
           old.content.interruptionLevel == .active,
           let trigger = old.trigger as? UNTimeIntervalNotificationTrigger {
            switch mode {
            case .repeating:
                if trigger.repeats, trigger.timeInterval == workSummaryInterval.seconds { return }
            case .waiting(let fire):
                if !trigger.repeats, let oldFire = trigger.nextTriggerDate(), oldFire > now {
                    if abs(oldFire.timeIntervalSince(fire)) < 2 { return }
                    // If only paused schedules remain open, do not reset an
                    // already reserved eligible follow-up at every foreground refresh.
                    if oldFire <= fire, WorkSummaryMode.hasOpen(reminders, now: now),
                       WorkSummaryMode.hasOpen(reminders, now: oldFire) { return }
                }
            case .off: break
            }
        }
        let content = UNMutableNotificationContent()
        content.title = "Работа"
        content.body = WorkSummaryMode.body
        content.sound = nil
        content.interruptionLevel = .active
        content.threadIdentifier = WorkSummaryMode.threadID
        // No per-task identity, action category, names, notes or sound.
        let trigger: UNTimeIntervalNotificationTrigger
        switch mode {
        case .repeating:
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: workSummaryInterval.seconds, repeats: true)
        case .waiting(let fire):
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, fire.timeIntervalSinceNow), repeats: false)
        case .off: return
        }
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        } catch {
            center.removePendingNotificationRequests(withIdentifiers: [id])
            warning = "Не удалось настроить сводку рабочих задач: " + error.localizedDescription
        }
        if dirty || !workHourlySummary { cancelWorkSummary() }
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
        content.title = "Пробное напоминание"
        content.body = "Так будет звучать уведомление."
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
        // One-time sound refresh; respect deliberate silence. The picker
        // still exposes all previously approved sounds.
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: "notifications.calmUpgrade65") {
            if defaults.string(forKey: NoticeTone.preferenceKey) != NoticeTone.silent.rawValue {
                tone = .calm
                tone.persist(to: defaults)
            }
            defaults.set(true, forKey: "notifications.calmUpgrade65")
        }
        UserDefaults.standard.removeObject(forKey: "notifications.allTimeSensitive")
        center.removePendingNotificationRequests(withIdentifiers: [testID])
        center.removeDeliveredNotifications(withIdentifiers: [testID])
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
        if UserDefaults.standard.object(forKey: ShoppingList.preferenceKey) != nil {
            if let data = UserDefaults.standard.data(forKey: ShoppingList.preferenceKey),
               let saved = try? JSONDecoder().decode(ShoppingList.self, from: data),
               Set(saved.items.map(\.id)).count == saved.items.count {
                shopping = saved
            } else {
                shoppingAvailable = false
            }
        }
    }
    private func persistShopping(_ next: ShoppingList) -> Bool {
        guard shoppingAvailable, let data = try? JSONEncoder().encode(next) else { return false }
        UserDefaults.standard.set(data, forKey: ShoppingList.preferenceKey)
        shopping = next
        return true
    }
    func addPurchase(_ name: String) -> Bool {
        var next = shopping
        return next.add(name) && persistShopping(next)
    }
    func renamePurchase(_ id: UUID, to name: String) -> Bool {
        var next = shopping
        return next.rename(id, to: name) && persistShopping(next)
    }
    func togglePurchase(_ id: UUID) -> Bool {
        var next = shopping
        return next.toggle(id) && persistShopping(next)
    }
    func removePurchase(_ id: UUID) -> Bool {
        var next = shopping
        next.remove(id)
        return persistShopping(next)
    }
    func clearPurchased() -> Bool {
        var next = shopping
        next.clearPurchased()
        return persistShopping(next)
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
    func upsert(_ r: Reminder) {
        guard remindersReadable else { warning = "Сохранённые напоминания недоступны. Новые данные не записаны."; return }
        if let i = reminders.firstIndex(where: { $0.id == r.id }) {
            var updated = r
            if r.isWork {
                // A notification may be completed while the editor is open.
                let live = reminders[i]
                updated.completed = live.completed
                updated.completedDisplayDates = live.completedDisplayDates
                updated.hiddenCompletionKeys = live.hiddenCompletionKeys
                updated.skippedOccurrenceKeys = live.skippedOccurrenceKeys
                updated.occurrenceMoves = live.occurrenceMoves
                updated.snoozed = live.snoozed
            }
            reminders[i] = updated
        } else { reminders.append(r) }
        save()
        invalidateWorkSummaryIfIdle()
        Task { await authorizeAndPlan() }
    }
    func noteReminderDate(_ id: UUID) -> Date? {
        reminders.first { $0.id == id && $0.noteLinkPreference == true && $0.enabled && !$0.archived }?.start
    }
    // Only the generic title and trigger time leave the notebook. Never copy text, title or category.
    @discardableResult
    func setNoteReminder(_ id: UUID, fire: Date?) -> Bool {
        guard remindersReadable else { return false }
        let existing = reminders.first { $0.id == id }
        guard existing == nil || existing?.noteLinkPreference == true else { return false }
        if let fire {
            if let existing, existing.start == fire && existing.enabled && !existing.archived { return true }
            guard fire > Date() else { return false }
            var reminder = Reminder()
            reminder.id = id
            reminder.title = "Проверить заметку"
            reminder.noteLinkPreference = true
            reminder.chosenIcon = .other
            reminder.start = fire
            reminder.rule = .once
            reminder.automaticRetry = false
            upsert(reminder)
        } else if existing != nil { remove(id) }
        return true
    }
    @discardableResult
    func moveWorkToTomorrow(_ id: UUID, due: Date) -> Bool {
        guard remindersReadable, let index = reminders.firstIndex(where: { $0.id == id }) else { return false }
        var next = reminders
        guard next[index].moveWorkToTomorrow(due, now: Date()),
              let encoded = try? JSONEncoder().encode(next) else { return false }
        // Persist the live record, not a stale editor snapshot.
        UserDefaults.standard.set(encoded, forKey: file)
        reminders = next
        // Reconcile the aggregate without touching the individual personal alerts.
        invalidateWorkSummaryIfIdle()
        Task { await replan() }
        return true
    }
    func saveMovedOccurrence(_ draft: Reminder, due: Date, target: Date) -> Bool {
        guard remindersReadable, let i = reminders.firstIndex(where: { $0.id == draft.id }) else { return false }
        let live = reminders[i]
        guard live.completed[live.key(due)] == nil, live.matchesOccurrence(due), !live.isSkipped(due) else { return false }
        var updated = draft
        // Never overwrite completion or postponement state that may have changed
        // while the editor was open.
        updated.completed = live.completed
        updated.completedDisplayDates = live.completedDisplayDates
        updated.hiddenCompletionKeys = live.hiddenCompletionKeys
        updated.skippedOccurrenceKeys = live.skippedOccurrenceKeys
        updated.occurrenceMoves = live.occurrenceMoves
        updated.snoozed = live.snoozed
        guard updated.moveOccurrence(due, to: target, now: Date()) else { return false }
        reminders[i] = updated
        save()
        invalidateWorkSummaryIfIdle()
        let now = Date()
        let prefix = draft.id.uuidString + "|" + updated.key(due) + "|"
        Task {
            let delivered = await center.deliveredNotifications()
            center.removeDeliveredNotifications(withIdentifiers: delivered.filter { $0.date <= now && $0.request.identifier.hasPrefix(prefix) }.map { $0.request.identifier })
            await authorizeAndPlan()
        }
        return true
    }
    func remove(_ id: UUID) {
        reminders.removeAll { $0.id == id }
        save()
        invalidateWorkSummaryIfIdle()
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
        invalidateWorkSummaryIfIdle()
        Task { await clearNotifications(prefix: id.uuidString + "|"); await replan() }
    }
    func skipReminderOccurrence(_ id: UUID, due: Date) {
        guard let i = reminders.firstIndex(where: { $0.id == id }),
              reminders[i].skipOccurrence(due) else { return }
        let prefix = id.uuidString + "|" + reminders[i].key(due) + "|"
        save()
        invalidateWorkSummaryIfIdle()
        Task { await clearNotifications(prefix: prefix); await replan() }
    }
    private func clearNotifications(prefix: String) async {
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })
        let delivered = await center.deliveredNotifications()
        center.removeDeliveredNotifications(withIdentifiers: delivered.map { $0.request.identifier }.filter { $0.hasPrefix(prefix) })
    }
    func setEnabled(_ id: UUID, _ enabled: Bool) { if let i = reminders.firstIndex(where: { $0.id == id }) { reminders[i].enabled = enabled; save(); invalidateWorkSummaryIfIdle(); Task { await authorizeAndPlan() } } }
    func hideHistory(_ id: UUID, key: String) {
        guard let i = reminders.firstIndex(where: { $0.id == id }), reminders[i].hideCompletion(key) else { return }
        if reminders[i].archived && reminders[i].visibleCompletions.isEmpty { reminders.remove(at: i) }
        save()
    }
    func clearCompletedPersonalHistory() async {
        guard remindersReadable else { warning = "Сохранённые напоминания недоступны."; return }
        let source = reminders.filter { !$0.isWork && !$0.visibleCompletions.isEmpty }
        guard !source.isEmpty else { return }
        let prefixes = source.flatMap { r in r.visibleCompletions.keys.map { r.id.uuidString + "|" + $0 + "|" } }
        let updated = CompletedHistoryCleanup.clearPersonal(reminders)
        guard let data = try? JSONEncoder().encode(updated) else { warning = "Не удалось очистить историю."; return }
        UserDefaults.standard.set(data, forKey: file)
        reminders = updated
        dirty = true
        let delivered = await center.deliveredNotifications()
        center.removeDeliveredNotifications(withIdentifiers: delivered.map(\.request.identifier).filter { id in prefixes.contains { id.hasPrefix($0) } })
        await replan()
    }
    func restoreHistory(_ id: UUID, key: String) async {
        guard let i = reminders.firstIndex(where: { $0.id == id }),
              reminders[i].restoreCompletion(key, now: Date()) else { return }
        save()
        invalidateWorkSummaryIfIdle()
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
        if sourceFire != nil && !reminders[i].sendsNotifications { return }
        let now = Date(), key = reminders[i].key(due)
        if let deferChoice {
            guard reminders[i].deferOccurrence(due: due, now: now, choice: deferChoice, sourceFire: sourceFire) else { return }
        } else {
            guard reminders[i].applyAction(due: due, now: now, snooze: snooze, sourceFire: sourceFire, snoozeChoice: snoozeChoice) else { return }
        }
        save()
        // Invalidate any in-flight reconciliation before the next suspension.
        invalidateWorkSummaryIfIdle()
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
            // 58 ordinary requests + 4 personal service requests + 1 work
            // summary + 1 sound test fit within the iOS 64-request queue.
            let plan = Planner.plan(snapshot, now: Date(), limit: 58)
            let existing = await center.pendingNotificationRequests()
            if dirty { continue }
            let previousRotation = phraseRotation
            let variants = phraseRotation.prepare(plan, reminders: snapshot, character: character)
            if phraseRotation != previousRotation { phraseRotation.persist() }
            let wanted = Set(plan.map(\.id))
            let byID = Dictionary(uniqueKeysWithValues: existing.map { ($0.identifier, $0) })
            center.removePendingNotificationRequests(withIdentifiers: existing.map(\.identifier).filter { $0 != testID && !personalSummaryIDs.contains($0) && $0 != WorkSummaryMode.requestID && !wanted.contains($0) })
            // Keep unchanged pending requests; do not reset their countdown.
            for n in plan {
                if dirty { break }
                guard let r = snapshot.first(where: { $0.id == n.reminderID }) else { continue }
                let delay = n.fire.timeIntervalSinceNow
                guard delay > 0 else { continue }
                let content = UNMutableNotificationContent()
                content.title = compactNotices ? r.title : "Не забыла?"
                content.sound = notificationSound(tone)
                content.interruptionLevel = .active
                content.body = compactNotices ? r.compactNotificationBody(at: n.index, occurrence: n.occurrence) :
                    r.notificationBody(at: n.index, occurrence: n.occurrence, character: character, variant: variants[n.id])
                if !r.medication && r.rule != .once && (!compactNotices || !Calendar.current.isDate(r.displayDate(n.occurrence), inSameDayAs: n.fire)) {
                    content.subtitle = r.displayDate(n.occurrence).formatted(date: .abbreviated, time: .shortened)
                }
                content.categoryIdentifier = r.medication ? "MED" : "TASK"
                content.threadIdentifier = separateTasks ? NotificationGrouping.taskThreadID(r.id) : NotificationGrouping.threadID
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
                catch { warning = "Не удалось запланировать уведомление: \(error.localizedDescription)" }
                if dirty { break }
            }
            if dirty { continue }
            await reconcileHourlyRefresh(existing, plan: plan)
            if dirty { continue }
            // Re-read after the personal refresh await; a mutation can have removed the Work ID.
            let workExisting = await center.pendingNotificationRequests()
            if dirty { continue }
            await reconcileWorkSummary(workExisting)
            if dirty { continue }
            let pending = await center.pendingNotificationRequests()
            if dirty { continue }
            let reminderRequests = pending.filter { $0.identifier != testID && !personalSummaryIDs.contains($0.identifier) && $0.identifier != WorkSummaryMode.requestID }
            scheduledCount = reminderRequests.count
            lastScheduled = reminderRequests.compactMap { ($0.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate() }.max()
            let delivered = await center.deliveredNotifications()
            let obsolete = delivered.compactMap { notice -> String? in
                if notice.request.content.title == "Не забыла? · Работа" { return notice.request.identifier }
                let info = notice.request.content.userInfo
                guard let raw = info["reminder"] as? String, let id = UUID(uuidString: raw),
                      let due = info["due"] as? Double,
                      let r = snapshot.first(where: { $0.id == id }) else { return nil }
                return !r.sendsNotifications || r.isSkipped(Date(timeIntervalSince1970: due)) || r.isSuspended(on: Date()) ? notice.request.identifier : nil
            }
            if !dirty && !obsolete.isEmpty { center.removeDeliveredNotifications(withIdentifiers: obsolete) }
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
        if await ReminderStore.shared.isPersonalSummary(notification.request.identifier) {
            guard await ReminderStore.shared.personalSummaryIsActionable() else {
                center.removeDeliveredNotifications(withIdentifiers: [notification.request.identifier])
                await ReminderStore.shared.replan()
                return []
            }
            return [.banner, .list]
        }
        if notification.request.identifier == WorkSummaryMode.requestID {
            guard await ReminderStore.shared.workSummaryIsActionable() else {
                center.removeDeliveredNotifications(withIdentifiers: [WorkSummaryMode.requestID])
                await ReminderStore.shared.replan()
                return []
            }
            return [.banner, .list]
        }
        if notification.request.content.title == "Не забыла? · Работа" {
            center.removeDeliveredNotifications(withIdentifiers: [notification.request.identifier])
            return []
        }
        await ReminderStore.shared.cleanDeliveredDuplicates(incoming: notification)
        return notification.request.content.sound == nil ? [.banner, .list] : [.banner, .list, .sound]
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let request = response.notification.request
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            if let destination = NotificationDestination.resolve(
                identifier: request.identifier, title: request.content.title,
                reminderID: request.content.userInfo["reminder"] as? String,
                dueSeconds: request.content.userInfo["due"] as? Double
            ) {
                await ReminderStore.shared.openNotification(destination)
                await ReminderStore.shared.replan()
            }
            return
        }
        if await ReminderStore.shared.isPersonalSummary(response.notification.request.identifier) {
            await ReminderStore.shared.replan()
            return
        }
        if response.notification.request.identifier == WorkSummaryMode.requestID {
            await ReminderStore.shared.replan()
            return
        }
        guard response.notification.request.content.title != "Не забыла? · Работа" else { return }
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
    // A one-time upgrade refresh gives SpringBoard an explicit new icon identity.
    // Keep an intentional nonfloral alternate; never clear data or preferences.
    @MainActor private func refreshGlowIconIfNeeded() {
        let defaults = UserDefaults.standard
        let key = "appearance.glowIconUpgrade63"
        guard !defaults.bool(forKey: key) else { return }
        let app = UIApplication.shared
        guard app.applicationState == .active, app.supportsAlternateIcons else { return }
        let selected = app.alternateIconName
        let hadPriorData = ["appearance.theme", "appearance.rhythm", "appearance.font", "reminders.v1", "appearance.glow"].contains { defaults.object(forKey: $0) != nil }
        defaults.set(true, forKey: key)
        if selected == "AppIconGlow" || selected == "AppIconLinen" || selected == "AppIconWarmMorning" { return }
        // New installations already have the new primary icon. A legacy or
        // cached icon is best refreshed on an upgrade, not on every launch.
        guard selected != nil || hadPriorData else { return }
        app.setAlternateIconName("AppIconGlow") { _ in
            // A declined or failed system change can be retried in Appearance.
        }
    }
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
                    do { try await Task.sleep(nanoseconds: 3_000_000_000) } catch { return }
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeOut(duration: 0.25)) { showSplash = false }
                    do { try await Task.sleep(nanoseconds: 350_000_000) } catch { return }
                    refreshGlowIconIfNeeded()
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


