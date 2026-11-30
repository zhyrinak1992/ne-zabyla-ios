import SwiftUI
import UserNotifications
import UIKit

@MainActor final class ReminderStore: ObservableObject {
    static let shared = ReminderStore()
    @Published private(set) var reminders: [Reminder] = []
    @Published var warning: String? = nil
    private let center = UNUserNotificationCenter.current()
    private var planning = false
    private var dirty = false
    private let file = "reminders.v1"
    private init() {
        if let data = UserDefaults.standard.data(forKey: file) {
            do { reminders = try JSONDecoder().decode([Reminder].self, from: data) }
            catch { warning = "Не удалось прочитать сохранённые напоминания." }
        }
    }
    func save() { do { UserDefaults.standard.set(try JSONEncoder().encode(reminders), forKey: file) } catch { warning = "Не удалось сохранить данные." } }
    func upsert(_ r: Reminder) { if let i = reminders.firstIndex(where: { $0.id == r.id }) { reminders[i] = r } else { reminders.append(r) }; save(); Task { await authorizeAndPlan() } }
    func remove(_ id: UUID) { reminders.removeAll { $0.id == id }; save(); Task { await replan() } }
    func setEnabled(_ id: UUID, _ enabled: Bool) { if let i = reminders.firstIndex(where: { $0.id == id }) { reminders[i].enabled = enabled; save(); Task { await authorizeAndPlan() } } }
    func authorizeAndPlan() async {
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined { do { _ = try await center.requestAuthorization(options: [.alert, .badge]) } catch { warning = error.localizedDescription } }
        let status = await center.notificationSettings()
        if status.authorizationStatus == .denied { warning = "Уведомления отключены. Разрешите их в настройках iPhone." }
        else if status.lockScreenSetting == .disabled { warning = "Показ на заблокированном экране выключен в настройках iPhone." }
        else { warning = nil }
        await replan()
    }
    func activeDue(_ r: Reminder, now: Date = Date()) -> Date? {
        let from = r.rule == .once ? r.start : r.start.addingTimeInterval(-86400)
        let dates = r.occurrences(from: from, through: now)
        if r.medication { return dates.last.flatMap { r.completed[r.key($0)] == nil ? $0 : nil } }
        return dates.reversed().first { r.completed[r.key($0)] == nil }
    }
    func nextDue(_ r: Reminder, now: Date = Date()) -> Date? {
        r.occurrences(from: now, through: now.addingTimeInterval(366*86400)).first { r.completed[r.key($0)] == nil }
    }
    func mark(_ id: UUID, due: Date, snooze: Bool) async {
        guard let i = reminders.firstIndex(where: { $0.id == id && $0.enabled }) else { return }
        let now = Date(), r = reminders[i], key = r.key(due)
        guard due <= now, r.completed[key] == nil,
              r.occurrences(from: due.addingTimeInterval(-1), through: due.addingTimeInterval(1)).contains(where: { r.key($0) == key }) else { return }
        if r.medication, activeDue(r, now: now).map({r.key($0)}) != key { return }
        if snooze { reminders[i].snoozed[key] = now.addingTimeInterval(600) }
        else { reminders[i].completed[key] = now; reminders[i].snoozed.removeValue(forKey: key) }
        save()
        let prefix = "\(id.uuidString)|\(key)|"
        let delivered = await center.deliveredNotifications()
        center.removeDeliveredNotifications(withIdentifiers: delivered.map { $0.request.identifier }.filter { $0.hasPrefix(prefix) })
        await replan()
    }
    func replan() async {
        dirty = true
        if planning { return }
        planning = true
        defer { planning = false }
        while dirty {
            dirty = false
            let snapshot = reminders
            let plan = Planner.plan(snapshot, now: Date())
            let existing = await center.pendingNotificationRequests()
            let wanted = Set(plan.map(\.id))
            center.removePendingNotificationRequests(withIdentifiers: existing.map(\.identifier).filter { !wanted.contains($0) })
            // Replace content for unchanged identifiers as well (e.g. edited wording).
            for n in plan {
                guard let r = snapshot.first(where: { $0.id == n.reminderID }) else { continue }
                let delay = n.fire.timeIntervalSinceNow
                guard delay > 0 else { continue }
                let content = UNMutableNotificationContent()
                content.title = "Не забыла?"
                content.body = r.body(at: n.index)
                content.categoryIdentifier = r.medication ? "MED" : "TASK"
                content.threadIdentifier = r.id.uuidString
                content.userInfo = ["reminder": r.id.uuidString, "due": n.occurrence.timeIntervalSince1970]
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, delay), repeats: false)
                do { try await center.add(UNNotificationRequest(identifier: n.id, content: content, trigger: trigger)) }
                catch { warning = "Не удалось запланировать уведомление: \(error.localizedDescription)" }
                if dirty { break }
            }
        }
    }
}
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let snooze = UNNotificationAction(identifier: "SNOOZE", title: "Через 10 минут", options: [])
        let done = UNNotificationAction(identifier: "DONE", title: "Готово", options: [])
        let taken = UNNotificationAction(identifier: "DONE", title: "Приняла", options: [])
        center.setNotificationCategories([UNNotificationCategory(identifier: "TASK", actions: [done,snooze], intentIdentifiers: [], options: []), UNNotificationCategory(identifier: "MED", actions: [taken,snooze], intentIdentifiers: [], options: [])])
        return true
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .list] }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard ["DONE","SNOOZE"].contains(response.actionIdentifier), let raw = response.notification.request.content.userInfo["reminder"] as? String, let id = UUID(uuidString: raw), let time = response.notification.request.content.userInfo["due"] as? Double else { return }
        await ReminderStore.shared.mark(id, due: Date(timeIntervalSince1970: time), snooze: response.actionIdentifier == "SNOOZE")
    }
}
@main struct NeZabylaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var store = ReminderStore.shared
    @Environment(\.scenePhase) private var phase
    var body: some Scene { WindowGroup { HomeView().environmentObject(store).environment(\.locale, Locale(identifier: "ru_RU")).onChange(of: phase) { p in if p == .active { Task { await store.replan() } } } } }
}
