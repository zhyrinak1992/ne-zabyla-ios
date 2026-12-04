import Foundation
var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!
func dt(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date { c.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))! }
func check(_ value: @autoclosure () -> Bool, _ label: String) { if !value() { fatalError("FAIL: \(label)") }; print("PASS: \(label)") }
var r = Reminder(); r.automaticRetry = true; r.title = "Принять таблетку"; r.start = dt(27,8); r.rule = .daily; r.medication = true; r.vary = true; r.customTimes[7] = ClockTime(dt(28,10,30), calendar: c); r.customTimes[1] = r.customTimes[7]
var other = Reminder(); other.automaticRetry = true; other.title = "РН-карты"; other.rule = .weeks; other.interval = 2; other.start = dt(25,14)
let friday = dt(27,8), saturday = dt(28,10,30)
let first = Planner.plan([r,other], now: dt(27,7,59), calendar: c)
check(first.contains { $0.reminderID == r.id && $0.fire == friday }, "Friday 08:00")
check(first.contains { $0.reminderID == r.id && $0.fire == dt(27,8,10) }, "Ignored alert -> 08:10")
check(first.contains { $0.reminderID == r.id && $0.fire == saturday }, "Saturday 10:30 reserved")
r.snoozed[r.key(friday)] = dt(27,8,21)
let snoozed = Planner.plan([r,other], now: dt(27,8,11), calendar: c)
check(snoozed.filter { $0.reminderID == r.id }.first?.fire == dt(27,8,21), "Snooze shifts ten minutes from tap, no earlier duplicate")
r.completed[r.key(friday)] = dt(27,8,22)
let done = Planner.plan([r,other], now: dt(27,8,22), calendar: c)
check(!done.contains { $0.reminderID == r.id && $0.occurrence == friday }, "Done cancels only Friday")
check(done.contains { $0.reminderID == other.id }, "Other reminder preserved")
check(done.contains { $0.reminderID == r.id && $0.fire == saturday }, "Saturday unchanged")
r.completed = [:]; r.snoozed = [:]
let rollover = Planner.plan([r], now: dt(28,10,31), calendar: c)
check(!rollover.contains { $0.occurrence == friday }, "Old medication occurrence expires")
check(rollover.contains { $0.occurrence == saturday }, "New medication occurrence active")
let next = other.occurrences(from: dt(26,0), through: dt(30,23).addingTimeInterval(30*86400), calendar: c)
check(next.first == other.start.addingTimeInterval(14*86400), "Two-week Wednesday cadence")
check(first.count <= 60 && Set(first.map(\.id)).count == first.count, "Queue cap and unique identifiers")
check(r.summary == "По будням в 08:00, по выходным в 10:30", "Russian summary")

var crowded = Reminder(); crowded.automaticRetry = true; crowded.title = "Ежедневные дела"; crowded.start = dt(1,8); crowded.rule = .daily
var payment = Reminder(); payment.automaticRetry = true; payment.title = "Оплатить сплит"; payment.start = dt(27,8)
let busy = Planner.plan([crowded,payment,r], now: dt(27,7,59), calendar: c)
check(busy.filter { $0.reminderID == payment.id }.count >= 8, "One overdue task cannot consume all retry slots")
check(busy.contains { $0.reminderID == r.id && $0.fire == dt(29,10,30) }, "Protect multiple future medication dates")
let tiny = Planner.plan([crowded,payment,r], now: dt(27,7,59), calendar: c, limit: 3)
check(Set(tiny.map(\.reminderID)).count == 3, "Reserve first alert for each task before retries")
check(Planner.plan([r], now: dt(27,7,59), calendar: c, limit: 0).isEmpty, "Zero capacity")
check(Planner.plan([crowded,payment,r], now: dt(27,7,59), calendar: c, limit: 100).count <= 60, "Hard capacity limit")
check(busy.map(\.id) == Planner.plan([r,payment,crowded], now: dt(27,7,59), calendar: c).map(\.id), "Deterministic independent of input order")
payment.enabled = false
check(!Planner.plan([crowded,payment,r], now: dt(27,7,59), calendar: c).contains { $0.reminderID == payment.id }, "Disabled task has no requests")
var old = Reminder(); old.automaticRetry = true; old.title = "Старое дело"; old.start = dt(1,8).addingTimeInterval(-400*86400); old.rule = .once
check(Planner.plan([old], now: dt(27,7,59), calendar: c).contains { $0.reminderID == old.id }, "Old one-time task remains open")

var action = Reminder(); action.start = friday; action.rule = .daily; action.medication = true
check(action.applyAction(due: friday, now: dt(27,8,11), snooze: true, sourceFire: dt(27,8,10), calendar: c), "Accept snooze from current notification")
check(action.snoozed[action.key(friday)] == dt(27,8,21), "Snooze anchored to tap")
check(!action.applyAction(due: friday, now: dt(27,8,12), snooze: true, sourceFire: dt(27,8,10), calendar: c), "Reject stale duplicate snooze")
check(action.applyAction(due: friday, now: dt(27,8,22), snooze: false, calendar: c), "Complete exact occurrence")
check(!action.applyAction(due: friday, now: dt(27,8,23), snooze: false, calendar: c), "Completion idempotent")
check(action.completed[action.key(friday)] == dt(27,8,22), "Original completion time preserved")
check(!action.applyAction(due: friday, now: dt(28,8,1), snooze: true, calendar: c), "Reject yesterday medication after today's dose")
check(action.openOccurrences(at: dt(28,8,1), calendar: c) == [dt(28,8)], "Only current medication is open")
var ordinary = action; ordinary.medication = false; ordinary.completed = [:]
check(ordinary.openOccurrences(at: dt(28,8,1), calendar: c) == [friday, dt(28,8)], "Ordinary overdue dates stay separate")
check(ordinary.applyAction(due: friday, now: dt(28,8,1), snooze: false, calendar: c), "Ordinary old occurrence can be marked")
check(ordinary.openOccurrences(at: dt(28,8,1), calendar: c) == [dt(28,8)], "Completing old occurrence keeps current open")

var quiet = Reminder(); quiet.start = friday; quiet.title = "Обычное дело"
check(!quiet.automaticRetry, "New reminder defaults to no automatic retries")
let quietFirst = Planner.plan([quiet], now: dt(27,7,59), calendar: c)
check(quietFirst.count == 1 && quietFirst.first?.fire == friday, "Single notice with automatic retry off")
check(Planner.plan([quiet], now: dt(27,8,1), calendar: c).isEmpty, "Ignored ordinary notice does not retry")
check(quiet.openOccurrences(at: dt(27,8,1), calendar: c) == [friday], "Ignored ordinary task stays open")
check(quiet.applyAction(due: friday, now: dt(27,8,13), snooze: true, calendar: c), "Manual snooze works with automatic retry off")
let quietSnooze = Planner.plan([quiet], now: dt(27,8,14), calendar: c)
check(quietSnooze.count == 1 && quietSnooze.first?.fire == dt(27,8,23), "Manual snooze produces exactly one notice")
check(Planner.plan([quiet], now: dt(27,8,24), calendar: c).isEmpty, "No automatic retry after manual snooze")
quiet.automaticRetry = true
check(Planner.plan([quiet], now: dt(27,8,14), calendar: c).count > 1, "Enabling automatic retries restores chain")
quiet.automaticRetry = false
check(Planner.plan([quiet], now: dt(27,8,14), calendar: c).count == 1, "Disabling automatic retries retains explicit snooze only")
quiet.snoozed = [:]; quiet.rule = .daily
let quietDaily = Planner.plan([quiet,r], now: dt(27,8,1), calendar: c)
check(quietDaily.contains { $0.reminderID == quiet.id && $0.fire == dt(28,8) }, "Regular schedule still works without retries")
check(quietDaily.filter { $0.reminderID == quiet.id }.allSatisfy { $0.fire == $0.occurrence && $0.occurrence > friday }, "Daily task only receives planned dates")
check(quietDaily.contains { $0.reminderID == r.id && $0.occurrence == friday }, "Other task retries independently")
let encoded = try! JSONEncoder().encode(quiet)
check(!(try! JSONDecoder().decode(Reminder.self, from: encoded)).automaticRetry, "Retry off survives persistence")
var legacy = try! JSONSerialization.jsonObject(with: encoded) as! [String: Any]
legacy.removeValue(forKey: "automaticRetryPreference")
let legacyData = try! JSONSerialization.data(withJSONObject: legacy)
check((try! JSONDecoder().decode(Reminder.self, from: legacyData)).automaticRetry, "Legacy reminders keep previous behavior")
var quietMed = Reminder(); quietMed.start = friday; quietMed.rule = .daily; quietMed.medication = true
check(quietMed.applyAction(due: friday, now: dt(28,7,55), snooze: true, calendar: c), "Manual medication snooze accepted before next occurrence")
let medPlan = Planner.plan([quietMed], now: dt(28,7,56), calendar: c)
check(!medPlan.contains { $0.occurrence == friday } && medPlan.contains { $0.fire == dt(28,8) }, "Manual snooze cannot cross next medication occurrence")

var customIntervalTask = Reminder()
customIntervalTask.start = dt(1,14)
customIntervalTask.rule = .days
customIntervalTask.interval = 17
let customFirst = customIntervalTask.start
let customSecond = c.date(byAdding: .day, value: 17, to: customFirst)!
let customThird = c.date(byAdding: .day, value: 34, to: customFirst)!
check(customIntervalTask.occurrences(from: customFirst, through: customThird, calendar: c) == [customFirst, customSecond, customThird], "Custom 17-day cadence across months")
check(customIntervalTask.applyAction(due: customFirst, now: customFirst.addingTimeInterval(3600), snooze: false, calendar: c), "Complete custom occurrence late")
check(Planner.plan([customIntervalTask], now: customFirst.addingTimeInterval(3600), calendar: c).first?.fire == customSecond, "Custom next date remains anchored")
let customRestored = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(customIntervalTask))
check(customRestored.rule == .days && customRestored.interval == 17, "Custom interval survives persistence")
customIntervalTask.interval = 365
let annualNext = c.date(byAdding: .day, value: 365, to: customFirst)!
check(Planner.plan([customIntervalTask], now: customFirst.addingTimeInterval(3600), calendar: c).first?.fire == annualNext, "Maximum custom day interval is planned")
customIntervalTask.rule = .weeks
customIntervalTask.interval = 2
check(customIntervalTask.occurrences(from: customFirst, through: c.date(byAdding: .day, value: 14, to: customFirst)!, calendar: c).count == 2, "Existing weekly recurrence unchanged")

var sectionTask = Reminder()
sectionTask.start = dt(27,8)
check(ReminderSection.today.matches(sectionTask, now: dt(27,7), calendar: c), "Today contains pending reminder")
check(ReminderSection.overdue.matches(sectionTask, now: dt(28,9), calendar: c), "Overdue contains yesterday unfinished")
check(ReminderSection.upcoming.matches(sectionTask, now: dt(26,9), calendar: c), "Upcoming contains future day")
check(sectionTask.applyAction(due: sectionTask.start, now: dt(28,9), snooze: false, calendar: c), "Complete overdue occurrence")
check(ReminderSection.completed.matches(sectionTask, now: dt(28,10), calendar: c), "Completed includes history")
check(!ReminderSection.overdue.matches(sectionTask, now: dt(28,10), calendar: c), "Completed is no longer overdue")
check(ReminderSection.today.matches(sectionTask, now: dt(28,10), calendar: c), "Today includes completion today")
sectionTask.enabled = false
check(ReminderSection.all.matches(sectionTask, now: dt(28,10), calendar: c), "All includes disabled")
check(NoticeTone.allCases.compactMap(\.filename) == ["air.wav", "calm.wav", "phone.wav", "lockscreen.wav", "reminder.wav", "message.wav"], "Exactly six approved custom sounds")
check(NoticeTone.silent.filename == nil, "Silent default has no sound file")

let toneSuite = "NeZabylaToneTest-" + UUID().uuidString
let toneDefaults = UserDefaults(suiteName: toneSuite)!
check(NoticeTone.load(from: toneDefaults) == .silent, "Silent on first installation")
for tone in NoticeTone.allCases {
    tone.persist(to: toneDefaults)
    check(NoticeTone.load(from: UserDefaults(suiteName: toneSuite)!) == tone, "Persist tone " + tone.rawValue)
}
toneDefaults.set("bell", forKey: NoticeTone.preferenceKey)
check(NoticeTone.load(from: toneDefaults) == .silent, "Retired custom sound becomes silent")
check(toneDefaults.string(forKey: NoticeTone.preferenceKey) == "silent", "Retired choice migration persisted")
toneDefaults.set("unknown", forKey: NoticeTone.preferenceKey)
check(NoticeTone.load(from: toneDefaults) == .silent, "Unknown tone falls back to silent")
toneDefaults.removePersistentDomain(forName: toneSuite)
