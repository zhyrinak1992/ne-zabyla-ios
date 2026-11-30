import Foundation
var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!
func dt(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date { c.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))! }
func check(_ value: @autoclosure () -> Bool, _ label: String) { if !value() { fatalError("FAIL: \(label)") }; print("PASS: \(label)") }
var r = Reminder(); r.title = "Принять таблетку"; r.start = dt(27,8); r.rule = .daily; r.medication = true; r.vary = true; r.customTimes[7] = ClockTime(dt(28,10,30), calendar: c); r.customTimes[1] = r.customTimes[7]
var other = Reminder(); other.title = "РН-карты"; other.rule = .weeks; other.interval = 2; other.start = dt(25,14)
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

var crowded = Reminder(); crowded.title = "Ежедневные дела"; crowded.start = dt(1,8); crowded.rule = .daily
var payment = Reminder(); payment.title = "Оплатить сплит"; payment.start = dt(27,8)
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
var old = Reminder(); old.title = "Старое дело"; old.start = dt(1,8).addingTimeInterval(-400*86400); old.rule = .once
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
