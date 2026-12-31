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

let characterSuite = "NeZabylaCharacterTest-" + UUID().uuidString
let characterDefaults = UserDefaults(suiteName: characterSuite)!
check(ReminderCharacter.load(from: characterDefaults) == .humorous, "Default character preserves humor")
var phraseTask = Reminder()
phraseTask.title = "Оплатить сплит 1650 ₽ до 15 декабря"
for character in ReminderCharacter.allCases {
    character.persist(to: characterDefaults)
    check(ReminderCharacter.load(from: characterDefaults) == character, "Character persists " + character.rawValue)
    phraseTask.vary = false
    check(phraseTask.body(at: 5, character: character) == phraseTask.title, "Unchanged user text " + character.rawValue)
    phraseTask.vary = true
    let bodies = (0..<4).map { phraseTask.body(at: $0, character: character) }
    check(bodies.allSatisfy { $0.hasPrefix(phraseTask.title + ". ") } && Set(bodies).count == 4, "Varied text retains title, amount and date " + character.rawValue)
    phraseTask.medication = true
    phraseTask.title = "Принять таблетку 20 мг"
    check((0..<8).allSatisfy { phraseTask.body(at: $0, character: character).hasPrefix(phraseTask.title + ". ") }, "Medication text retained " + character.rawValue)
    phraseTask.vary = false
    check(phraseTask.body(at: 0, character: character) == phraseTask.title && phraseTask.body(at: 1, character: character).hasSuffix("Уже приняла?"), "Medication repeats still ask " + character.rawValue)
    phraseTask.medication = false
    phraseTask.title = "Оплатить сплит 1650 ₽ до 15 декабря"
}
characterDefaults.set("unknown", forKey: ReminderCharacter.preferenceKey)
check(ReminderCharacter.load(from: characterDefaults) == .humorous, "Unknown character falls back to humor")
characterDefaults.removePersistentDomain(forName: characterSuite)
var delightA = Reminder()
delightA.start = dt(27,8)
var delightB = Reminder()
delightB.start = dt(27,18)
let delightNow = dt(27,19)
check(DailyDelight.message(for: [], now: delightNow, calendar: c) == nil, "No celebration on empty day")
check(DailyDelight.message(for: [delightA, delightB], now: delightNow, calendar: c) == nil, "No celebration with unfinished tasks")
check(delightA.applyAction(due: delightA.start, now: dt(27,9), snooze: false, calendar: c), "Complete first daily task")
check(DailyDelight.message(for: [delightA, delightB], now: dt(27,9), calendar: c) == nil, "Future task prevents early celebration")
check(delightB.applyAction(due: delightB.start, now: delightNow, snooze: false, calendar: c), "Complete last daily task")
let delightMessage = DailyDelight.message(for: [delightA, delightB], now: delightNow, calendar: c)
check(delightMessage != nil, "All today's scheduled tasks completed")
check(DailyDelight.message(for: [delightA, delightB], now: dt(27,20), calendar: c) == delightMessage, "Daily celebration stable")
check(DailyDelight.message(for: [delightA, delightB], now: dt(28,9), calendar: c) == nil, "No leftover celebration next day")
var disabledDelight = Reminder()
disabledDelight.start = dt(27,10)
disabledDelight.enabled = false
check(DailyDelight.message(for: [delightA, disabledDelight], now: delightNow, calendar: c) != nil, "Disabled reminder excluded")
var nextDayDelight = Reminder()
nextDayDelight.start = dt(28,8)
check(DailyDelight.message(for: [delightA, nextDayDelight], now: delightNow, calendar: c) != nil, "Tomorrow does not block today's celebration")

for style in ReminderCharacter.allCases {
    for medication in [false, true] {
        var r = Reminder()
        r.title = medication ? "Принять таблетку 20 мг" : "Оплатить сплит 1650 ₽ до 15 декабря"
        r.medication = medication
        r.vary = true
        let bodies = (0..<ReminderCharacter.variantCount).map { r.body(at: 0, character: style, variant: $0) }
        check(Set(bodies).count == 400 && bodies.allSatisfy { $0.hasPrefix(r.title + ". ") }, "400 distinct variants preserve source " + style.rawValue + " medication=" + String(medication))
        if medication {
            check(bodies.allSatisfy { $0.contains("таблет") || $0.contains("приём") || $0.contains("приёме") }, "Medication confirmations retained")
        }
    }
}
var rotating = Reminder()
rotating.title = "Оплатить сплит"
rotating.vary = true
rotating.rule = .weeks
rotating.interval = 2
rotating.start = dt(27,8)
let nextSplit = c.date(byAdding: .day, value: 14, to: rotating.start)!
let thirdSplit = c.date(byAdding: .day, value: 28, to: rotating.start)!
let one = PlannedNotice(reminderID: rotating.id, occurrence: rotating.start, fire: rotating.start, index: 0)
let two = PlannedNotice(reminderID: rotating.id, occurrence: nextSplit, fire: nextSplit, index: 0)
let three = PlannedNotice(reminderID: rotating.id, occurrence: thirdSplit, fire: thirdSplit, index: 0)
let snoozedNotice = PlannedNotice(reminderID: rotating.id, occurrence: rotating.start, fire: rotating.start.addingTimeInterval(660), index: 1)
var rotation = PhraseRotation()
let initialVariants = rotation.prepare([one, two], reminders: [rotating], character: .humorous)
check(initialVariants[one.id] != initialVariants[two.id], "Biweekly initial notifications differ")
check(rotation.prepare([two, one], reminders: [rotating], character: .humorous) == initialVariants, "Unchanged reservations survive replanning and order changes")
let rotationSuite = "NeZabylaRotationTest-" + UUID().uuidString
let rotationDefaults = UserDefaults(suiteName: rotationSuite)!
rotation.persist(to: rotationDefaults)
var restoredRotation = PhraseRotation.load(from: rotationDefaults)
check(restoredRotation == rotation, "Phrase rotation survives app restart")
let followup = restoredRotation.prepare([snoozedNotice, two, three], reminders: [rotating], character: .humorous)
check(followup[two.id] == initialVariants[two.id], "Next regular date keeps its assigned phrase")
check(followup[snoozedNotice.id] != initialVariants[one.id] && followup[snoozedNotice.id] != followup[two.id], "Snoozing gets a fresh phrase")
check(Set(followup.values).count == 3 && followup[three.id] != initialVariants[one.id], "Additional recurrence receives fresh phrase")
var longRotation = PhraseRotation()
var seenVariants = Set<Int>()
for day in 0..<400 {
    let due = c.date(byAdding: .day, value: day * 14, to: rotating.start)!
    let n = PlannedNotice(reminderID: rotating.id, occurrence: due, fire: due, index: 0)
    let variant = longRotation.prepare([n], reminders: [rotating], character: .humorous)[n.id]!
    seenVariants.insert(variant)
}
check(seenVariants.count == 400, "400 recurring notifications without variant repetition before wrap")
let afterWrap = PlannedNotice(reminderID: rotating.id, occurrence: c.date(byAdding: .day, value: 5600, to: rotating.start)!, fire: c.date(byAdding: .day, value: 5600, to: rotating.start)!, index: 0)
check(longRotation.prepare([afterWrap], reminders: [rotating], character: .humorous)[afterWrap.id] == 0, "Finite bank cycles after exhaustion")
rotating.vary = false
check(restoredRotation.prepare([two], reminders: [rotating], character: .humorous).isEmpty, "Disabled variation does not consume new variants")
check(rotating.body(at: 0, character: .humorous, variant: 23) == rotating.title, "Original text unaffected by variant")
rotationDefaults.removePersistentDomain(forName: rotationSuite)

var notebook = ThoughtNotebook()
var idea = Thought()
idea.text = "  Купить подарок\nУточнить размер  "
let thoughtTime = dt(27,8)
check(notebook.upsert(idea, now: thoughtTime), "Save multiline unscheduled thought")
check(notebook.notes.count == 1 && notebook.notes[0].text == "Купить подарок\nУточнить размер", "Thought preserves lines and trims outer whitespace")
var blankIdea = Thought()
blankIdea.text = " \n "
check(!notebook.upsert(blankIdea) && notebook.notes.count == 1, "Blank thought rejected")
let beforeDraft = notebook
let ideaReminder = notebook.notes[0].reminderDraft(now: thoughtTime)
check(ideaReminder.id == idea.id && ideaReminder.title == notebook.notes[0].text && ideaReminder.rule == .once && ideaReminder.start > thoughtTime, "Conversion draft retains note identity and text")
check(notebook == beforeDraft, "Opening or cancelling conversion does not consume note")
check(Planner.plan([], now: thoughtTime, calendar: c).isEmpty, "Unscheduled notes never enter notification queue")
idea.text = "Купить подарок для мамы"
check(notebook.upsert(idea, now: dt(27,9)) && notebook.notes.count == 1, "Editing note does not duplicate")
check(notebook.notes[0].created == thoughtTime && notebook.notes[0].updated == dt(27,9), "Thought creation date preserved")
var anotherIdea = Thought()
anotherIdea.text = "Почитать книгу"
check(notebook.upsert(anotherIdea, now: dt(27,10)) && notebook.ordered.first?.id == anotherIdea.id, "Most recently updated note first")
let restoredNotebook = try! JSONDecoder().decode(ThoughtNotebook.self, from: JSONEncoder().encode(notebook))
check(restoredNotebook == notebook, "Notebook survives serialization")
notebook.remove(idea.id)
check(notebook.notes.count == 1 && notebook.notes.first?.id == anotherIdea.id, "Removing converted or deleted note preserves other notes")

    
// A custom retry interval belongs to the reminder, not the current occurrence.
var customRetry = Reminder()
customRetry.start = dt(27,8)
customRetry.rule = .daily
customRetry.medication = true
customRetry.automaticRetry = true
customRetry.retryMinutes = 15
let customRetryFirst = Planner.plan([customRetry], now: dt(27,7,59), calendar: c)
check(customRetryFirst.contains { $0.fire == dt(27,8,15) }, "Custom retry 15 minutes")
check(!customRetryFirst.contains { $0.fire == dt(27,8,10) }, "No fixed ten-minute auto retry")
check(customRetry.applyAction(due: dt(27,8), now: dt(27,8,16), snooze: false, calendar: c), "Complete after second alert")
let customRetryTomorrow = Planner.plan([customRetry], now: dt(27,8,16), calendar: c)
check(!customRetryTomorrow.contains { $0.occurrence == dt(27,8) }, "Completion removes only current occurrence")
check(customRetryTomorrow.contains { $0.fire == dt(28,8) } && customRetryTomorrow.contains { $0.fire == dt(28,8,15) } && customRetryTomorrow.contains { $0.fire == dt(28,8,30) }, "Tomorrow repeats automatically at same custom interval")
let restoredRetry = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(customRetry))
check(restoredRetry.retryMinutes == 15 && restoredRetry.automaticRetry, "Custom retry survives restart")
var oldRetryJSON = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(customRetry)) as! [String: Any]
oldRetryJSON.removeValue(forKey: "retryMinutesPreference")
let oldRetryData = try! JSONSerialization.data(withJSONObject: oldRetryJSON)
check((try! JSONDecoder().decode(Reminder.self, from: oldRetryData)).retryMinutes == 10, "Legacy reminders keep 10-minute interval")
var otherRetry = customRetry
otherRetry.id = UUID()
otherRetry.retryMinutes = 30
let independentRetries = Planner.plan([customRetry, otherRetry], now: dt(28,7,59), calendar: c)
check(independentRetries.contains { $0.reminderID == customRetry.id && $0.fire == dt(28,8,15) } && independentRetries.contains { $0.reminderID == otherRetry.id && $0.fire == dt(28,8,30) } && !independentRetries.contains { $0.reminderID == otherRetry.id && $0.fire == dt(28,8,15) }, "Independent per-reminder intervals")
customRetry.automaticRetry = false
check(!Planner.plan([customRetry], now: dt(28,7,59), calendar: c).contains { $0.fire == dt(28,8,15) }, "Disabling auto retry still works")
check(Reminder.validRetryMinutes(0) == 10 && Reminder.validRetryMinutes(1441) == 10 && Reminder.validRetryMinutes(1) == 1 && Reminder.validRetryMinutes(1440) == 1440, "Retry interval bounds")

    
// Lock-screen calendar deferrals: never complete the task or move future recurrences.
var filterTask = Reminder()
filterTask.start = dt(27,18)
filterTask.title = "Купить фильтр"
filterTask.automaticRetry = true
filterTask.retryMinutes = 15
let oldFilterDue = filterTask.start
check(filterTask.deferOccurrence(due: oldFilterDue, now: dt(27,18,1), choice: .tomorrowMorning, sourceFire: oldFilterDue, calendar: c), "One-time task postponed from notification")
check(filterTask.start == dt(28,9) && filterTask.completed.isEmpty, "Tomorrow morning at 09:00 without completing")
check(!ReminderSection.today.matches(filterTask, now: dt(27,18,2), calendar: c) && ReminderSection.upcoming.matches(filterTask, now: dt(27,18,2), calendar: c), "Postponed task moves to upcoming")
let filterPlan = Planner.plan([filterTask], now: dt(27,18,2), calendar: c)
check(filterPlan.first?.fire == dt(28,9) && filterPlan.contains { $0.fire == dt(28,9,15) }, "No alerts tonight; selected retry resumes tomorrow")
check(!filterTask.applyAction(due: oldFilterDue, now: dt(27,18,3), snooze: false, sourceFire: oldFilterDue, calendar: c), "Old notification cannot complete moved task")
let filterRestored = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(filterTask))
check(filterRestored.start == dt(28,9), "Moved date survives restart")
check(filterTask.deferOccurrence(due: dt(28,9), now: dt(28,11), choice: .tomorrow, calendar: c) && filterTask.start == dt(29,9), "Tomorrow retains scheduled time and can defer repeatedly")
var recurringDefer = Reminder()
recurringDefer.start = dt(27,18)
recurringDefer.rule = .weeks
recurringDefer.interval = 1
recurringDefer.automaticRetry = true
check(recurringDefer.deferOccurrence(due: dt(27,18), now: dt(27,18,1), choice: .tomorrowMorning, calendar: c), "Recurring ordinary task supports individual deferral")
check(recurringDefer.start == dt(27,18) && recurringDefer.displayDate(dt(27,18), calendar: c) == dt(28,9), "Recurring schedule preserved")
check(!ReminderSection.today.matches(recurringDefer, now: dt(27,19), calendar: c) && !ReminderSection.overdue.matches(recurringDefer, now: dt(28,8), calendar: c) && ReminderSection.today.matches(recurringDefer, now: dt(28,8), calendar: c), "Recurring deferral displays in correct day and not overdue")
let recurringDeferPlan = Planner.plan([recurringDefer], now: dt(27,19), calendar: c)
check(recurringDeferPlan.first?.fire == dt(28,9) && recurringDeferPlan.contains { $0.fire == dt(27,18).addingTimeInterval(7*86400) }, "Deferred alert and future weekly date both reserved")
check(!recurringDefer.applyAction(due: dt(27,18), now: dt(27,19), snooze: false, sourceFire: dt(27,18), calendar: c), "Stale action rejected after recurring deferral")
check(recurringDefer.applyAction(due: dt(27,18), now: dt(28,9,1), snooze: false, sourceFire: dt(28,9), calendar: c), "Deferred occurrence can be completed tomorrow")
var medicineDefer = Reminder()
medicineDefer.medication = true
medicineDefer.start = dt(27,8)
check(!medicineDefer.deferOccurrence(due: dt(27,8), now: dt(27,8,1), choice: .tomorrowMorning, calendar: c), "Calendar deferral prohibited for medication")
var quietDefer = Reminder()
quietDefer.start = dt(27,18)
check(quietDefer.deferOccurrence(due: dt(27,18), now: dt(27,19), choice: .tomorrow, calendar: c), "Ordinary one-time deferral with auto retry off")
let quietDeferPlan = Planner.plan([quietDefer], now: dt(27,19), calendar: c)
check(quietDeferPlan.count == 1 && quietDeferPlan.first?.fire == dt(28,18), "Deferred quiet task gets exactly one notification")


// Calendar-year recurrence (not a fixed 365-day interval).
func annualDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9) -> Date {
    c.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}
var yearlyTask = Reminder()
yearlyTask.start = annualDate(2027,3,1)
yearlyTask.rule = .yearly
yearlyTask.automaticRetry = true
yearlyTask.retryMinutes = 15
let yearFirst = yearlyTask.start
let yearNext = annualDate(2028,3,1)
check(yearlyTask.occurrences(from: yearFirst, through: annualDate(2029,3,1), calendar: c) == [yearFirst, yearNext, annualDate(2029,3,1)], "Yearly repeats on same calendar date through leap year")
check(yearlyTask.applyAction(due: yearFirst, now: yearFirst.addingTimeInterval(1800), snooze: false, calendar: c), "Complete annual task late")
let yearPlan = Planner.plan([yearlyTask], now: yearFirst.addingTimeInterval(1800), calendar: c)
check(yearPlan.first?.fire == yearNext && yearPlan.contains { $0.fire == yearNext.addingTimeInterval(900) }, "Next year's date and retry interval unchanged after completion")
let restoredYearly = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(yearlyTask))
check(restoredYearly.rule == .yearly && restoredYearly.completed == yearlyTask.completed, "Annual rule and history survive persistence")
var leapYearTask = Reminder()
leapYearTask.start = annualDate(2028,2,29)
leapYearTask.rule = .yearly
check(leapYearTask.occurrences(from: leapYearTask.start, through: annualDate(2032,2,29), calendar: c) == [annualDate(2028,2,29), annualDate(2029,2,28), annualDate(2030,2,28), annualDate(2031,2,28), annualDate(2032,2,29)], "February 29 uses February 28 in non-leap years and returns to February 29")
check(RepeatRule.allCases.contains(.yearly) && RepeatRule.yearly.label == "Раз в год", "Annual recurrence available in editor")


// Multi-month calendar recurrence, including a dedicated six-month option.
for step in 1...12 {
    var multiMonth = Reminder()
    multiMonth.rule = .months
    multiMonth.interval = step
    multiMonth.start = annualDate(2027,1,15)
    let expected = (0...3).map { c.date(byAdding: .month, value: $0 * step, to: multiMonth.start)! }
    check(multiMonth.occurrences(from: expected[0], through: expected[3], calendar: c) == expected, "Calendar month interval: \(step)")
}
var halfYearTask = Reminder()
halfYearTask.rule = .halfYearly
halfYearTask.start = annualDate(2027,8,31)
halfYearTask.automaticRetry = true
halfYearTask.retryMinutes = 20
let halfFirst = halfYearTask.start
let halfSecond = annualDate(2028,2,29)
let halfThird = annualDate(2028,8,31)
check(halfYearTask.occurrences(from: halfFirst, through: halfThird, calendar: c) == [halfFirst, halfSecond, halfThird], "Half-year recurrence preserves original day after short month")
check(halfYearTask.applyAction(due: halfFirst, now: halfFirst.addingTimeInterval(3600), snooze: false, calendar: c), "Complete half-year task late")
let halfPlan = Planner.plan([halfYearTask], now: halfFirst.addingTimeInterval(3600), calendar: c)
check(halfPlan.first?.fire == halfSecond && halfPlan.contains { $0.fire == halfSecond.addingTimeInterval(1200) }, "Half-year next occurrence and retries remain anchored")
let restoredHalfYear = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(halfYearTask))
check(restoredHalfYear.rule == .halfYearly && restoredHalfYear.completed == halfYearTask.completed, "Half-year rule and history persist")
var shortMonthTask = Reminder()
shortMonthTask.rule = .months
shortMonthTask.interval = 2
shortMonthTask.start = annualDate(2027,12,31)
check(shortMonthTask.occurrences(from: shortMonthTask.start, through: annualDate(2028,8,31), calendar: c) == [annualDate(2027,12,31), annualDate(2028,2,29), annualDate(2028,4,30), annualDate(2028,6,30), annualDate(2028,8,31)], "Multi-month end-of-month fallback never drifts")
let restoredMonths = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(shortMonthTask))
check(restoredMonths.rule == .months && restoredMonths.interval == 2, "Custom month interval persists")
check(RepeatRule.halfYearly.label == "Раз в полгода", "Dedicated half-year menu item")


// Automatic local icons and optional manual overrides do not affect planning.
check(ReminderIcon.infer(title: "Проверка РН-карт", medication: false) == .work, "RN cards choose work icon")
check(ReminderIcon.infer(title: "Купить картридж", medication: false) == .shopping, "Shopping icon")
check(ReminderIcon.infer(title: "Позвонить врачу", medication: false) == .phone, "Call intent wins over doctor")
check(ReminderIcon.infer(title: "Купить таблетки", medication: false) == .shopping, "Purchase intent wins over medicine")
check(ReminderIcon.infer(title: "Любое название", medication: true) == .medicine, "Medication type wins")
check(ReminderIcon.infer(title: "Оплатить кредит", medication: false) == .money, "Finance icon")
check(ReminderIcon.infer(title: "Сделать что-нибудь", medication: false) == .other, "Unknown title falls back")
var iconTask = Reminder()
iconTask.title = "Купить картридж"
iconTask.start = dt(27,9)
iconTask.rule = .months
iconTask.interval = 3
check(iconTask.repeatCaption == "Каждые 3 мес." && iconTask.resolvedIcon == .shopping, "Real schedule caption and auto icon")
let planBeforeIcon = Planner.plan([iconTask], now: dt(27,8), calendar: c).map { $0.id }
iconTask.chosenIcon = .work
check(iconTask.resolvedIcon == .work, "Manual override wins")
let restoredIcon = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(iconTask))
check(restoredIcon.chosenIcon == .work && restoredIcon.resolvedIcon == .work, "Manual choice persists")
check(Planner.plan([iconTask], now: dt(27,8), calendar: c).map { $0.id } == planBeforeIcon, "Icon changes do not affect notifications")
var oldIconJSON = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(iconTask)) as! [String: Any]
oldIconJSON.removeValue(forKey: "iconPreference")
let oldIconData = try! JSONSerialization.data(withJSONObject: oldIconJSON)
let oldIconTask = try! JSONDecoder().decode(Reminder.self, from: oldIconData)
check(oldIconTask.chosenIcon == nil && oldIconTask.resolvedIcon == .shopping && oldIconTask.id == iconTask.id, "Old data remains readable and auto-classified")
iconTask.chosenIcon = nil
iconTask.title = "Позвонить врачу"
check(iconTask.resolvedIcon == .phone, "Reset to automatic responds to title changes")
iconTask.iconPreference = "unknown-future-icon"
check(iconTask.resolvedIcon == .phone, "Unknown stored preference safely falls back")


// Extra lock-screen snooze intervals keep the automatic retry interval independent.
check(SnoozeChoice.choices(medication: true).map { $0.minutes } == [10,5,15,30,60], "Medication notification choices")
check(SnoozeChoice.choices(medication: false).map { $0.minutes } == [10,30,60], "Task notification choices")
check(SnoozeChoice(rawValue: "SNOOZE") == .ten, "Old notification action still works")
for choice in SnoozeChoice.allCases {
    var task = Reminder()
    task.start = dt(27,8)
    task.automaticRetry = true
    task.retryMinutes = 20
    let now = dt(27,8,1)
    let target = now.addingTimeInterval(Double(choice.minutes) * 60)
    check(task.applyAction(due: task.start, now: now, snooze: true, sourceFire: task.start, snoozeChoice: choice, calendar: c), "Accept selected snooze \(choice.minutes)")
    let planned = Planner.plan([task], now: now, calendar: c)
    check(planned.first?.fire == target && planned.contains { $0.fire == target.addingTimeInterval(1200) }, "Resume existing retry interval after selected snooze")
    check(!task.applyAction(due: task.start, now: now.addingTimeInterval(1), snooze: true, sourceFire: task.start, snoozeChoice: choice, calendar: c), "Reject stale duplicate action")
    task.automaticRetry = false
    let quiet = Planner.plan([task], now: now, calendar: c)
    check(quiet.count == 1 && quiet.first?.fire == target, "Quiet task produces one selected snooze")
}
check(DeferChoice.evening.date(from: dt(27,10), due: dt(27,9), calendar: c) == dt(27,19), "Evening uses same-day 19:00")
check(DeferChoice.evening.date(from: dt(27,20), due: dt(27,9), calendar: c) == dt(28,19), "Past evening rolls to next 19:00")
var eveningTask = Reminder()
eveningTask.start = dt(27,9)
check(eveningTask.deferOccurrence(due: eveningTask.start, now: dt(27,10), choice: .evening, calendar: c) && eveningTask.start == dt(27,19), "One-time task moves to evening")
var medEvening = Reminder()
medEvening.medication = true
medEvening.start = dt(27,8)
check(!medEvening.deferOccurrence(due: medEvening.start, now: dt(27,10), choice: .evening, calendar: c), "No calendar evening deferral for medication")
var nextDoseGuard = Reminder()
nextDoseGuard.medication = true
nextDoseGuard.rule = .daily
nextDoseGuard.start = dt(27,8)
nextDoseGuard.automaticRetry = true
check(nextDoseGuard.applyAction(due: dt(27,8), now: dt(28,7,30), snooze: true, snoozeChoice: .hour, calendar: c), "Medication hour snooze accepted before next occurrence")
let nextDosePlan = Planner.plan([nextDoseGuard], now: dt(28,7,30), calendar: c)
check(!nextDosePlan.contains { $0.occurrence == dt(27,8) } && nextDosePlan.contains { $0.fire == dt(28,8) }, "Snoozing never delays next scheduled dose")


// Grouped notification presentation never changes pending delivery or completion identity.
let groupingID = UUID()
let otherGroupingID = UUID()
let stamps = [
    DeliveredNoticeStamp(identifier: "first", reminderID: groupingID, occurrence: dt(27,8), deliveredAt: dt(27,8)),
    DeliveredNoticeStamp(identifier: "second", reminderID: groupingID, occurrence: dt(27,8), deliveredAt: dt(27,8,30)),
    DeliveredNoticeStamp(identifier: "third", reminderID: groupingID, occurrence: dt(27,8), deliveredAt: dt(27,9)),
    DeliveredNoticeStamp(identifier: "other-task", reminderID: otherGroupingID, occurrence: dt(27,8), deliveredAt: dt(27,8)),
    DeliveredNoticeStamp(identifier: "other-occurrence", reminderID: groupingID, occurrence: dt(28,8), deliveredAt: dt(28,8))
]
check(NotificationGrouping.olderDuplicates(stamps) == ["first","second"], "Only old delivered retries of same occurrence removed")
check(NotificationGrouping.olderDuplicates([]).isEmpty, "Empty notification center is unchanged")


// Calendar, visible history deletion and explicit undo.
var historyTask = Reminder()
historyTask.start = dt(27,8)
historyTask.rule = .daily
let historyKey = historyTask.key(historyTask.start)
check(historyTask.applyAction(due: historyTask.start, now: dt(27,8,2), snooze: false, calendar: c), "Complete history task")
check(historyTask.hideCompletion(historyKey), "Hide completed history")
check(historyTask.visibleCompletions.isEmpty && historyTask.completed[historyKey] != nil, "History deletion retains completion tombstone")
check(!ReminderSection.completed.matches(historyTask, now: dt(27,9), calendar: c), "Hidden history removed from completed section")
check(!Planner.plan([historyTask], now: dt(27,9), calendar: c).contains { $0.occurrence == dt(27,8) }, "Deleted history never revives")
check(Planner.plan([historyTask], now: dt(27,9), calendar: c).contains { $0.fire == dt(28,8) }, "Following date unaffected")
check(ReminderCalendar.entries([historyTask], from: dt(27,0), through: dt(28,23), calendar: c).map { $0.date } == [dt(28,8)], "Calendar hides removed history, shows future occurrence")
var undoTask = Reminder()
undoTask.start = dt(27,8)
undoTask.rule = .daily
let undoKey = undoTask.key(undoTask.start)
check(undoTask.applyAction(due: undoTask.start, now: dt(27,8,1), snooze: false, calendar: c), "Complete before undo")
check(undoTask.restoreCompletion(undoKey, now: dt(27,8,2), calendar: c), "Undo mistaken completion")
check(undoTask.completed.isEmpty && undoTask.openOccurrences(at: dt(27,8,2), calendar: c) == [dt(27,8)], "Undo restores active occurrence")
check(Planner.plan([undoTask], now: dt(27,8,2), calendar: c).contains { $0.fire == dt(27,8,2).addingTimeInterval(5) }, "Undo schedules new alert even without retries")
var calendarMoved = Reminder()
calendarMoved.start = dt(27,18)
calendarMoved.rule = .weeks
check(calendarMoved.deferOccurrence(due: calendarMoved.start, now: dt(27,18,1), choice: .tomorrowMorning, calendar: c), "Move calendar occurrence")
check(ReminderCalendar.entries([calendarMoved], from: dt(27,0), through: dt(28,23), calendar: c).map { $0.date } == [dt(28,9)], "Calendar follows deferral")
check(calendarMoved.applyAction(due: calendarMoved.start, now: dt(28,9,1), snooze: false, calendar: c), "Complete moved occurrence")
check(ReminderCalendar.entries([calendarMoved], from: dt(27,0), through: dt(28,23), calendar: c).first?.date == dt(28,9), "Completed moved event remains on actual scheduled day")
var medUndo = Reminder()
medUndo.medication = true
medUndo.rule = .daily
medUndo.start = dt(27,8)
check(medUndo.applyAction(due: medUndo.start, now: dt(27,8,1), snooze: false, calendar: c), "Medication marked")
check(!medUndo.canRestoreCompletion(medUndo.key(medUndo.start), now: dt(28,9), calendar: c), "Old medication completion cannot reactivate previous dose")
let historyRestored = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(historyTask))
check(historyRestored.visibleCompletions.isEmpty && historyRestored.completed == historyTask.completed, "Hidden history persists")
var legacyCalendarJSON = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(undoTask)) as! [String: Any]
legacyCalendarJSON.removeValue(forKey: "hiddenCompletionKeys")
legacyCalendarJSON.removeValue(forKey: "completedDisplayDates")
let legacyCalendarData = try! JSONSerialization.data(withJSONObject: legacyCalendarJSON)
check((try! JSONDecoder().decode(Reminder.self, from: legacyCalendarData)).id == undoTask.id, "Legacy reminders decode")


// Deleting a series with history and skipping exactly one recurrence.
var archiveTask = Reminder()
archiveTask.start = dt(27,8)
archiveTask.rule = .daily
archiveTask.medication = true
check(archiveTask.applyAction(due: archiveTask.start, now: dt(27,8,1), snooze: false, calendar: c), "Complete before archive")
archiveTask.archive()
check(archiveTask.archived && !archiveTask.enabled, "Archive stops series")
check(Planner.plan([archiveTask], now: dt(27,9), calendar: c).isEmpty, "Archived series sends no notifications")
check(ReminderSection.completed.matches(archiveTask, now: dt(27,9), calendar: c) && !ReminderSection.all.matches(archiveTask, now: dt(27,9), calendar: c), "Archive only in history")
check(ReminderCalendar.entries([archiveTask], from: dt(27,0), through: dt(28,23), calendar: c).map { $0.date } == [dt(27,8)], "Archive retains completed calendar history only")
var skipTask = Reminder()
skipTask.start = dt(27,8)
skipTask.rule = .daily
skipTask.medication = true
skipTask.automaticRetry = true
check(skipTask.skipOccurrence(dt(28,8), calendar: c), "Skip a single dose reminder")
check(skipTask.openOccurrences(at: dt(28,9), calendar: c).isEmpty, "Skipped dose never revives older dose")
check(!skipTask.applyAction(due: dt(28,8), now: dt(28,9), snooze: false, calendar: c), "Skipped dose rejects stale actions")
check(!Planner.plan([skipTask], now: dt(28,9), calendar: c).contains { $0.occurrence == dt(28,8) }, "Skipped dose not scheduled")
check(Planner.plan([skipTask], now: dt(28,9), calendar: c).contains { $0.occurrence == dt(29,8) }, "Next dose remains scheduled")
check(ReminderCalendar.entries([skipTask], from: dt(28,0), through: dt(29,23), calendar: c).map { $0.date } == [dt(29,8)], "Skipped date absent from calendar")
let persistedArchive = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(archiveTask))
check(persistedArchive.archived && persistedArchive.visibleCompletions.count == 1, "Archived state and history persist")


// Retired native screen mode: preserve data and effective alert behavior.
var formerMirror = Reminder()
formerMirror.start = dt(27,8)
formerMirror.rule = .daily
formerMirror.nativeMirrorPreference = true
formerMirror.automaticRetry = true
let formerID = formerMirror.id
let formerStart = formerMirror.start
check(formerMirror.applyAction(due: dt(27,8), now: dt(27,8,1), snooze: false, calendar: c), "Complete before migration")
let formerHistory = formerMirror.completed
let oldData = try! JSONEncoder().encode(formerMirror)
var migratedMirror = try! JSONDecoder().decode(Reminder.self, from: oldData)
check(migratedMirror.retireNativeMirror(), "Retire old screen mode")
check(migratedMirror.nativeMirrorPreference == nil && !migratedMirror.automaticRetry, "Former screen mode keeps single alert")
check(migratedMirror.id == formerID && migratedMirror.start == formerStart && migratedMirror.completed == formerHistory, "Identity, schedule, history preserved")
check(!migratedMirror.retireNativeMirror(), "Migration idempotent")
let migratedPlan = Planner.plan([migratedMirror], now: dt(27,9), calendar: c)
check(migratedPlan.filter { $0.occurrence == dt(28,8) }.count == 1, "Next occurrence delivered locally")
var normalReminder = Reminder()
normalReminder.automaticRetry = true
normalReminder.nativeMirrorPreference = false
check(normalReminder.retireNativeMirror() && normalReminder.automaticRetry, "Normal retry preference preserved")
check(!normalReminder.retireNativeMirror(), "No further migration")


// Browsing a day uses the same occurrence identities, completion history and effective dates as the calendar.
var browseTask = Reminder()
browseTask.title = "Browse daily"
browseTask.start = dt(27,8)
browseTask.rule = .daily
browseTask.completed[browseTask.key(dt(27,8))] = dt(27,8,2)
let previousDay = ReminderCalendar.dayEntries([browseTask], day: dt(27,17), calendar: c)
check(previousDay.count == 1 && previousDay.first?.completed == true && previousDay.first?.due == dt(27,8), "Day browser shows completed previous occurrence")
let nextDay = ReminderCalendar.dayEntries([browseTask], day: dt(28,17), calendar: c)
check(nextDay.count == 1 && nextDay.first?.completed == false && nextDay.first?.due == dt(28,8), "Day browser shows upcoming occurrence without changing prior completion")
check(ReminderCalendar.dayEntries([browseTask], day: dt(26,12), calendar: c).isEmpty, "Day browser before task start is empty")
check(ReminderCalendar.shiftDay(dt(30,18), by: 1, calendar: c) == c.date(byAdding: .day, value: 1, to: dt(30,0)), "Day browser crosses month boundary")
check(ReminderCalendar.shiftDay(dt(28,18), by: -1, calendar: c) == dt(27,0), "Day browser goes back one calendar day")
var midnightTask = Reminder()
midnightTask.start = dt(28,0)
midnightTask.rule = .once
check(ReminderCalendar.dayEntries([midnightTask], day: dt(27,12), calendar: c).isEmpty, "Midnight task belongs only to next day")
check(ReminderCalendar.dayEntries([midnightTask], day: dt(28,12), calendar: c).count == 1, "Midnight task included on correct day")


// Shopping checklist is independent of scheduled reminders.
var basket = ShoppingList()
check(!basket.add("   "), "Shopping rejects blank names")
check(basket.add("  Молоко  ") && basket.add("Яйца — 10 шт."), "Shopping adds and trims entries")
let milkID = basket.items[0].id
let eggsID = basket.items[1].id
check(basket.items[0].name == "Молоко", "Shopping trims name")
check(basket.pending.map(\.id) == [eggsID, milkID], "54: newly added purchases appear first")
check(basket.toggle(milkID) && basket.purchased.map(\.id) == [milkID] && basket.pending.map(\.id) == [eggsID], "Purchased moves out of pending")
let basketData = try! JSONEncoder().encode(basket)
var loadedBasket = try! JSONDecoder().decode(ShoppingList.self, from: basketData)
check(loadedBasket == basket, "Shopping persists IDs and purchased state")
check(loadedBasket.toggle(milkID) && loadedBasket.pending.map(\.id) == [eggsID, milkID], "54: restored entry keeps its original chronological position")
var newBasket = loadedBasket
check(newBasket.add("Чай") && newBasket.pending.map(\.name) == ["Чай", "Яйца — 10 шт.", "Молоко"], "54: newly added purchase appears first after loading old saved data")
check(loadedBasket.rename(eggsID, to: "Яйца — 20 шт.") && !loadedBasket.rename(eggsID, to: " "), "Edit preserves identity and rejects blanks")
check(loadedBasket.toggle(milkID), "Purchase again")
loadedBasket.clearPurchased()
check(loadedBasket.items.map(\.id) == [eggsID] && loadedBasket.items.first?.name == "Яйца — 20 шт.", "Clear purchased preserves pending")
loadedBasket.remove(eggsID)
check(loadedBasket.items.isEmpty, "Delete individual purchase")
check(ShoppingList.preferenceKey != ThoughtNotebook.preferenceKey && ShoppingList.preferenceKey != "reminders.v1", "Shopping storage isolated")


// Stop the independent stack heartbeat when the final actionable reminder is done.
var refreshTask = Reminder()
refreshTask.title = "Refresh task"
refreshTask.start = dt(27,8)
refreshTask.rule = .once
refreshTask.automaticRetry = false
let refreshDue = dt(27,8)
let refreshNow = dt(27,8,1)
check(StackRefreshMode.resolve([], enabled: true, now: refreshNow, nextFire: nil, calendar: c) == .off, "Empty list stops heartbeat")
check(StackRefreshMode.resolve([refreshTask], enabled: true, now: refreshNow, nextFire: nil, calendar: c) == .repeating, "An open due single-alert task keeps heartbeat")
check(StackRefreshMode.resolve([refreshTask], enabled: false, now: refreshNow, nextFire: nil, calendar: c) == .off, "Disabled switch stops heartbeat")
check(StackRefreshMode.resolve([refreshTask], enabled: true, now: dt(27,7), nextFire: refreshDue, calendar: c) == .waiting(dt(27,8,30)), "Future task reserves only one silent follow-up")
var refreshSecond = refreshTask
refreshSecond.id = UUID()
check(refreshTask.applyAction(due: refreshDue, now: refreshNow, snooze: false, calendar: c), "Complete first task")
check(StackRefreshMode.resolve([refreshTask, refreshSecond], enabled: true, now: refreshNow, nextFire: nil, calendar: c) == .repeating, "One remaining open task preserves heartbeat")
check(refreshSecond.applyAction(due: refreshDue, now: refreshNow, snooze: false, calendar: c), "Complete last task")
check(StackRefreshMode.resolve([refreshTask, refreshSecond], enabled: true, now: refreshNow, nextFire: nil, calendar: c) == .off, "Completion of last task stops heartbeat")
var refreshDaily = Reminder()
refreshDaily.start = refreshDue
refreshDaily.rule = .daily
refreshDaily.medication = true
check(refreshDaily.applyAction(due: refreshDue, now: refreshNow, snooze: false, calendar: c), "Complete current daily occurrence")
let refreshTomorrow = dt(28,8)
check(StackRefreshMode.resolve([refreshDaily], enabled: true, now: refreshNow, nextFire: refreshTomorrow, calendar: c) == .waiting(dt(28,8,30)), "Daily completion pauses until next occurrence")
check(StackRefreshMode.resolve([refreshDaily], enabled: true, now: dt(28,8,1), nextFire: nil, calendar: c) == .repeating, "New daily occurrence restarts heartbeat")
var refreshSnoozed = Reminder()
refreshSnoozed.start = refreshDue
refreshSnoozed.snoozed[refreshSnoozed.key(refreshDue)] = dt(27,9)
check(StackRefreshMode.resolve([refreshSnoozed], enabled: true, now: refreshNow, nextFire: dt(27,9), calendar: c) == .waiting(dt(27,9,30)), "Snoozed task pauses heartbeat")
refreshSnoozed.enabled = false
check(StackRefreshMode.resolve([refreshSnoozed], enabled: true, now: dt(27,10), nextFire: nil, calendar: c) == .off, "Disabled task does not keep heartbeat")


// Date-specific notes and federal holiday exclusions preserve the recurrence anchor.
func holidayDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    c.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}
let dec29 = holidayDate(2026, 12, 29, 9)
let dec30 = holidayDate(2026, 12, 30, 9)
let dec31 = holidayDate(2026, 12, 31, 9)
let jan11 = holidayDate(2027, 1, 11, 9)
let jan12 = holidayDate(2027, 1, 12, 9)
var cardTask = Reminder()
cardTask.title = "РН карты"
cardTask.start = dec29
cardTask.rule = .weekdays
cardTask.setNote("Пополнить на 70 000 ₽", on: dec30, calendar: c)
check(cardTask.notificationBody(at: 0, occurrence: dec29, calendar: c) == cardTask.title, "Note does not appear on previous occurrence")
check(cardTask.notificationBody(at: 0, occurrence: dec30, calendar: c).contains("70 000 ₽"), "Date note appears on initial alert")
check(cardTask.notificationBody(at: 2, occurrence: dec30, calendar: c).contains("70 000 ₽"), "Retries retain exact occurrence note")
check(!cardTask.notificationBody(at: 0, occurrence: jan11, calendar: c).contains("70 000"), "No note on later date")
check(RussianHolidays.name(on: dec31, calendar: c) != nil && RussianHolidays.name(on: jan11, calendar: c) == nil, "New Year holiday spans both years and ends Jan 10")
check(RussianHolidays.name(on: holidayDate(2027, 2, 22), calendar: c) != nil && RussianHolidays.isTransferredWorkday(holidayDate(2027, 2, 20), calendar: c), "February transfer")
check(RussianHolidays.name(on: holidayDate(2027, 5, 3), calendar: c) != nil && RussianHolidays.name(on: holidayDate(2027, 5, 10), calendar: c) != nil, "May transfers")
check(RussianHolidays.name(on: holidayDate(2027, 6, 14), calendar: c) != nil && RussianHolidays.name(on: holidayDate(2027, 11, 5), calendar: c) != nil, "June and November transfers")
check(RussianHolidays.name(on: holidayDate(2027, 12, 31), calendar: c) != nil && RussianHolidays.name(on: holidayDate(2028, 3, 8), calendar: c) != nil, "December transfer and fixed future holiday")
check(!cardTask.isSkipped(dec31, calendar: c), "Holiday exclusion is opt-in")
cardTask.skipHolidays = true
let holidayPlan = Planner.plan([cardTask], now: dec29.addingTimeInterval(-60), calendar: c)
check(holidayPlan.contains { $0.occurrence == dec30 } && holidayPlan.contains { $0.occurrence == jan11 }, "Holiday plan schedules before and after break")
check(holidayPlan.allSatisfy { !cardTask.isSuspended(on: $0.fire, calendar: c) && !cardTask.isSkipped($0.occurrence, calendar: c) }, "No notification from paused days or on paused dates")
check(cardTask.displayedOccurrences(from: dec29, through: jan12, calendar: c) == [dec29, dec30, jan11, jan12], "Calendar excludes holidays and resumes schedule")
check(cardTask.openOccurrences(at: holidayDate(2027, 1, 4, 12), calendar: c).isEmpty, "Previously overdue task is inactive during pause")
cardTask.completed[cardTask.key(dec29)] = dec29
cardTask.completed[cardTask.key(dec30)] = dec30
check(cardTask.openOccurrences(at: jan11, calendar: c) == [jan11], "Skipped dates do not become overdue")
cardTask.pausedPeriods = [ReminderPause(from: jan11, through: jan12, calendar: c)]
check(cardTask.displayedOccurrences(from: jan11, through: holidayDate(2027, 1, 13, 9), calendar: c) == [holidayDate(2027, 1, 13, 9)], "Manual pause inclusive; resumes following day")
let rereadCard = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(cardTask))
check(rereadCard.skipHolidays && rereadCard.note(on: dec30, calendar: c) == "Пополнить на 70 000 ₽" && rereadCard.pausedPeriods == cardTask.pausedPeriods, "Exceptions and notes persist")
var medHoliday = cardTask
medHoliday.medication = true
check(!medHoliday.isSkipped(dec31, calendar: c), "Medication unaffected even if old holiday preference exists")
var retryHoliday = Reminder()
retryHoliday.title = "Рабочее дело"
retryHoliday.start = holidayDate(2026, 12, 30, 23, 50)
retryHoliday.rule = .daily
retryHoliday.automaticRetry = true
retryHoliday.skipHolidays = true
let retryHolidayPlan = Planner.plan([retryHoliday], now: retryHoliday.start.addingTimeInterval(-60), calendar: c)
check(retryHolidayPlan.contains { $0.fire == retryHoliday.start } && retryHolidayPlan.allSatisfy { !retryHoliday.isSuspended(on: $0.fire, calendar: c) }, "Retries cannot spill into holidays")
var manualSkip = Reminder()
manualSkip.start = dec29
manualSkip.rule = .daily
manualSkip.pausedPeriods = [ReminderPause(from: dec30, through: dec30, calendar: c)]
check(manualSkip.displayedOccurrences(from: dec29, through: dec31, calendar: c) == [dec29, dec31], "Skip exactly one occurrence")
check(!manualSkip.applyAction(due: dec30, now: dec31, snooze: false, calendar: c), "Stale notification for skipped date rejected")
check(manualSkip.allowedSnooze(dec30, calendar: c) == dec31, "Snoozes do not fire on skipped dates")
let legacyCard = try! JSONDecoder().decode(Reminder.self, from: legacyData)
check(!legacyCard.skipHolidays && legacyCard.dateNotes == nil && legacyCard.pausedPeriods == nil, "Old data retains unchanged schedule")

check(StackRefreshMode.openTitles([], now: refreshNow, calendar: c).isEmpty, "Empty summary has no tasks")


// A manual exception changes only an individual occurrence's date and time.
var brushes50 = Reminder()
brushes50.title = "Помыть кисти"
brushes50.start = dt(28,9)
brushes50.rule = .weeks
brushes50.interval = 1
brushes50.automaticRetry = false
let original50 = brushes50.start
let moved50 = dt(29,12)
let following50 = original50.addingTimeInterval(7 * 86400)
brushes50.setNote("Примечание этой даты", on: original50, calendar: c)
check(brushes50.moveOccurrence(original50, to: moved50, now: dt(27,8), calendar: c), "50: move Saturday to Sunday")
check(brushes50.start == original50 && brushes50.occurrences(from: original50, through: following50, calendar: c) == [original50, following50], "50: original Saturday cadence unchanged")
check(brushes50.displayedOccurrences(from: original50, through: moved50.addingTimeInterval(-1), calendar: c).isEmpty, "50: original calendar date hidden")
check(brushes50.displayedOccurrences(from: moved50, through: moved50, calendar: c) == [original50], "50: moved date visible with original key")
let movePlan50 = Planner.plan([brushes50], now: dt(27,8), calendar: c)
check(movePlan50.contains { $0.occurrence == original50 && $0.fire == moved50 } && movePlan50.contains { $0.occurrence == following50 && $0.fire == following50 }, "50: notifications moved independently")
check(!movePlan50.contains { $0.fire == original50 }, "50: no old notification")
check(brushes50.notificationBody(at: 0, occurrence: original50, calendar: c).contains("Примечание"), "50: occurrence note retained")
check(!brushes50.applyAction(due: original50, now: original50, snooze: false, calendar: c), "50: stale action cannot complete before new date")
check(brushes50.applyAction(due: original50, now: moved50, snooze: false, calendar: c), "50: complete moved occurrence")
check(brushes50.completed[brushes50.key(following50)] == nil && brushes50.displayDate(original50, calendar: c) == moved50, "50: history keeps moved date and next occurrence open")
let restored50 = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(brushes50))
check(restored50.occurrenceMoves == brushes50.occurrenceMoves && restored50.completed == brushes50.completed, "50: exception persists with history")
check(legacyCard.occurrenceMoves == nil, "50: old data decodes without migration")
var early50 = Reminder()
early50.start = original50
early50.rule = .weeks
early50.interval = 1
let earlyTarget50 = dt(27,12)
check(early50.moveOccurrence(original50, to: earlyTarget50, now: dt(27,8), calendar: c), "50: can move earlier")
check(early50.openOccurrences(at: earlyTarget50, calendar: c) == [original50], "50: earlier date is actionable")
check(Planner.plan([early50], now: dt(27,8), calendar: c).contains { $0.occurrence == original50 && $0.fire == earlyTarget50 }, "50: earlier alert scheduled")
check(early50.applyAction(due: original50, now: earlyTarget50, snooze: false, calendar: c), "50: earlier date can be completed")
var same50 = Reminder()
same50.start = original50
same50.rule = .weeks
same50.interval = 1
check(same50.moveOccurrence(original50, to: dt(28,15), now: dt(27,8), calendar: c) && same50.displayDate(original50, calendar: c) == dt(28,15), "50: same-day manual move visible")
var trash50 = ShoppingList()
check(trash50.add("Хлеб") && trash50.add("Молоко"), "50: shopping setup")
let bread50 = trash50.items[0].id
let milk50 = trash50.items[1].id
check(trash50.toggle(bread50) && trash50.pending.map(\.id) == [milk50] && trash50.purchased.map(\.id) == [bread50], "50: check immediately moves to trash")
check(trash50.toggle(bread50) && trash50.pending.count == 2, "50: restore preserves identity")
check(trash50.toggle(bread50), "50: move back to trash")
trash50.remove(bread50)
check(trash50.purchased.isEmpty && trash50.pending.map(\.id) == [milk50], "50: permanent single deletion leaves active items")

// Work tasks keep their independent views and completion identity, but no longer notify.
var work55 = Reminder()
work55.workPreference = true
work55.title = "Сверка"
work55.workNote = "Оплаты и касса"
work55.start = dt(27, 15)
work55.rule = .daily
work55.automaticRetry = true
work55.retryMinutes = 30
var personal55 = Reminder()
personal55.title = "Личное"
personal55.start = dt(27, 15)
check(WorkPlanner.personal([work55, personal55]).map(\.id) == [personal55.id], "55: personal views exclude work")
check(WorkPlanner.work([work55, personal55]).map(\.id) == [work55.id], "55: work views exclude personal")
check(!legacyCard.isWork && legacyCard.workPreference == nil, "55: legacy reminders remain personal")
let encoded55 = try! JSONEncoder().encode(work55)
let decoded55 = try! JSONDecoder().decode(Reminder.self, from: encoded55)
check(decoded55.isWork && decoded55.workNote == "Оплаты и касса" && decoded55.retryMinutes == 30, "55: work scope and note persist")
let notices55 = Planner.plan([work55, personal55], now: dt(27, 14), calendar: c)
check(notices55.allSatisfy { $0.reminderID == personal55.id } && !notices55.isEmpty, "57: no work alerts, personal alerts stay scheduled")
check(Planner.plan([decoded55], now: dt(27,14), calendar: c).isEmpty, "57: existing work retries suppressed")
check(work55.workNote == "Оплаты и касса", "57: work note preserved without an alert")
check(StackRefreshMode.resolve([work55], enabled: true, now: dt(27,16), nextFire: nil, calendar: c) == .off, "57: work cannot start quiet heartbeat")
check(StackRefreshMode.openTitles([work55], now: dt(27,16), calendar: c).isEmpty, "57: work not in quiet summary")
check(StackRefreshMode.openTitles([work55,personal55], now: dt(27,16), calendar: c) == ["Личное"], "57: only personal in quiet summary")
check(work55.canCompleteWork(dt(27,15), now: dt(27,10), calendar: c), "55: complete work earlier on selected day")
check(!work55.canCompleteWork(dt(28,15), now: dt(27,10), calendar: c), "55: no early completion on future day")
check(!personal55.applyAction(due: dt(27,15), now: dt(27,10), snooze: false, calendar: c), "55: personal early completion unchanged")
check(!work55.applyAction(due: dt(28,15), now: dt(27,10), snooze: false, calendar: c), "55: future work not marked")
check(work55.applyAction(due: dt(27,15), now: dt(27,10), snooze: false, calendar: c), "55: early completion records occurrence")
check(Planner.plan([work55], now: dt(27,10), calendar: c).isEmpty, "57: work completion never sends alert")
check(WorkPlanner.monthEntries([work55], day: dt(28,0), calendar: c).contains { $0.due == dt(28,15) && !$0.completed }, "57: next work day preserved in planner")
check(work55.restoreCompletion(work55.key(dt(27,15)), now: dt(27,11), calendar: c), "55: undo early work check")
check(work55.completed.isEmpty && work55.snoozed.isEmpty && Planner.plan([work55], now: dt(27,11), calendar: c).isEmpty, "57: undo restores work task without alert")
let overdue55 = WorkPlanner.overdue([work55, personal55], now: dt(29,12), calendar: c)
check(overdue55.map(\.due) == [dt(27,15),dt(28,15)], "55: previous daily tasks remain overdue separately")
check(work55.applyAction(due: dt(27,15), now: dt(29,12), snooze: false, calendar: c), "55: clear old task independently")
check(WorkPlanner.overdue([work55], now: dt(29,12), calendar: c).map(\.due) == [dt(28,15)], "55: overdue clears only selected occurrence")
let monthly55 = WorkPlanner.monthEntries([work55,personal55], day: dt(27,0), calendar: c)
check(monthly55.count == 4 && monthly55.first?.completed == true, "55: month shows history and planned dates only for work")
check(WorkPlanner.period(dt(10,9), calendar: c) == 0 && WorkPlanner.period(dt(11,9), calendar: c) == 1 && WorkPlanner.period(dt(21,9), calendar: c) == 2, "55: monthly period boundaries")
var endMonth55 = Reminder()
endMonth55.workPreference = true
endMonth55.start = c.date(from: DateComponents(year: 2027, month: 1, day: 31, hour: 9))!
endMonth55.rule = .monthly
let marchEnd55 = c.date(from: DateComponents(year: 2027, month: 3, day: 31, hour: 23))!
let dates55 = endMonth55.occurrences(from: endMonth55.start, through: marchEnd55, calendar: c)
check(dates55.map { c.component(.day, from: $0) } == [31,28,31], "55: month-end deadline clamps and returns to original day")
endMonth55.workPreference = nil
check(endMonth55.occurrences(from: endMonth55.start, through: marchEnd55, calendar: c).map { c.component(.day, from: $0) } == [31,31], "55: personal monthly short-month skip unchanged")


// 57: one-button personal history cleanup. Do not revive medications,
// regular occurrences or unfinished tasks; leave Work and notes intact.
var repeat57 = Reminder()
repeat57.start = dt(27,8); repeat57.rule = .daily; repeat57.automaticRetry = true
check(repeat57.applyAction(due: dt(27,8), now: dt(27,9), snooze: false, calendar: c), "57: complete repeating task")
var medicine57 = Reminder()
medicine57.start = dt(27,8); medicine57.rule = .daily; medicine57.medication = true
check(medicine57.applyAction(due: dt(27,8), now: dt(27,8,2), snooze: false, calendar: c), "57: complete medication")
var once57 = Reminder()
once57.start = dt(27,9)
check(once57.applyAction(due: dt(27,9), now: dt(27,10), snooze: false, calendar: c), "57: complete one-off")
var archived57 = repeat57; archived57.id = UUID(); archived57.archive()
var pending57 = Reminder(); pending57.start = dt(28,9)
var note57 = Reminder(); note57.noteLinkPreference = true; note57.start = dt(28,10)
let cleaned57 = CompletedHistoryCleanup.clearPersonal([repeat57, medicine57, once57, archived57, work55, pending57, note57])
check(cleaned57.count == 5 && !cleaned57.contains { $0.id == once57.id || $0.id == archived57.id }, "57: finished one-off and archived history gone")
let cleanedRepeat57 = cleaned57.first { $0.id == repeat57.id }!
let cleanedMed57 = cleaned57.first { $0.id == medicine57.id }!
check(cleanedRepeat57.visibleCompletions.isEmpty && cleanedRepeat57.completed == repeat57.completed, "57: completed repeats hidden, tombstones preserved")
check(cleanedMed57.visibleCompletions.isEmpty && cleanedMed57.completed == medicine57.completed, "57: medication completion cannot reappear")
check(!ReminderSection.today.matches(cleanedRepeat57, now: dt(27,10), calendar: c), "57: removed history is hidden from Today")
check(!ReminderSection.completed.matches(cleanedRepeat57, now: dt(27,10), calendar: c), "57: completed section empty")
check(ReminderCalendar.dayEntries([cleanedRepeat57], day: dt(27,0), calendar: c).isEmpty, "57: completed calendar entry hidden")
let plan57 = Planner.plan(cleaned57, now: dt(27,10), calendar: c)
check(!plan57.contains { ($0.reminderID == repeat57.id || $0.reminderID == medicine57.id) && $0.occurrence == dt(27,8) }, "57: deleted history never revives")
check(plan57.contains { $0.reminderID == repeat57.id && $0.fire == dt(28,8) } && plan57.contains { $0.reminderID == medicine57.id && $0.fire == dt(28,8) }, "57: future repeat alerts retained")
check(plan57.contains { $0.reminderID == pending57.id } && plan57.contains { $0.reminderID == note57.id }, "57: unfinished personal and note reminders unchanged")
check(cleaned57.first { $0.id == work55.id }?.completed == work55.completed, "57: work completion history unaffected")
check(CompletedHistoryCleanup.clearPersonal(cleaned57).count == cleaned57.count, "57: cleanup idempotent")

// 58: quick next-day move from the Work planner only.
var move58 = Reminder()
move58.title = "Сверка"; move58.workPreference = true
move58.start = dt(27,15); move58.rule = .daily; move58.workNote = "Касса"
move58.setNote("Примечание пятницы", on: dt(27,15), calendar: c)
check(move58.moveWorkToTomorrow(dt(27,15), now: dt(27,10), calendar: c), "58: move today's work before scheduled hour")
check(move58.start == dt(27,15) && move58.displayDate(dt(27,15), calendar: c) == dt(28,15), "58: only selected occurrence moved")
check(ReminderCalendar.dayEntries([move58], day: dt(27,0), calendar: c).isEmpty, "58: removed from today")
let tomorrow58 = ReminderCalendar.dayEntries([move58], day: dt(28,0), calendar: c)
check(tomorrow58.count == 2 && Set(tomorrow58.map(\.due)) == Set([dt(27,15), dt(28,15)]), "58: both moved and regularly scheduled tasks visible separately")
check(move58.note(on: dt(27,15), calendar: c) == "Примечание пятницы" && move58.workNote == "Касса", "58: note and work detail retained")
check(!move58.moveWorkToTomorrow(dt(27,15), now: dt(27,10), calendar: c), "58: repeat tap cannot postpone future occurrence")
check(!move58.moveWorkToTomorrow(dt(29,15), now: dt(27,10), calendar: c), "58: future work is ineligible")
check(move58.applyAction(due: dt(27,15), now: dt(28,10), snooze: false, calendar: c), "58: moved task can be completed tomorrow before due time")
check(move58.completed[move58.key(dt(28,15))] == nil && move58.displayDate(dt(29,15), calendar: c) == dt(29,15), "58: tomorrow's original task and later dates remain open")
check(!move58.moveWorkToTomorrow(dt(27,15), now: dt(28,12), calendar: c), "58: completed work is ineligible")
check(Planner.plan([move58], now: dt(27,10), calendar: c).isEmpty, "58: move never schedules work notifications")
var once58 = Reminder()
once58.workPreference = true; once58.start = dt(25,11)
once58.setNote("Сдать отчёт", on: dt(25,11), calendar: c)
once58.setNote("Заранее записано", on: dt(28,11), calendar: c)
let id58 = once58.id
check(once58.moveWorkToTomorrow(dt(25,11), now: dt(27,18), calendar: c), "58: overdue one-off moves to tomorrow from current day")
check(once58.id == id58 && once58.start == dt(28,11) && once58.rule == .once, "58: actual one-off date updated, same record")
check(once58.note(on: dt(28,11), calendar: c) == "Сдать отчёт\nЗаранее записано", "58: existing and moved date notes preserved")
check(WorkPlanner.overdue([once58], now: dt(27,18), calendar: c).isEmpty && ReminderCalendar.dayEntries([once58], day: dt(28,0), calendar: c).count == 1, "58: one-off leaves overdue and appears tomorrow")
let restored58 = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(once58))
check(restored58.start == dt(28,11) && restored58.dateNotes == once58.dateNotes, "58: postponement persists")
var paused58 = Reminder()
paused58.workPreference = true; paused58.start = dt(27,11); paused58.rule = .daily
paused58.pausedPeriods = [ReminderPause(from: dt(28,0), through: dt(28,23), calendar: c)]
check(!paused58.moveWorkToTomorrow(paused58.start, now: dt(27,12), calendar: c) && paused58.occurrenceMoves == nil, "58: paused tomorrow blocks move without silent skip")
var personal58 = Reminder(); personal58.start = dt(27,11)
check(!personal58.moveWorkToTomorrow(personal58.start, now: dt(27,12), calendar: c), "58: personal reminders unaffected")

// 60: one independent Work summary. Never restore individual work alerts.
let summaryNow60 = dt(27, 16)
var work60 = Reminder()
work60.workPreference = true
work60.title = "Личный рабочий заголовок"
work60.workNote = "Не показывать"
work60.start = dt(27, 15)
var workOther60 = work60; workOther60.id = UUID()
var future60 = work60; future60.id = UUID(); future60.start = dt(28, 18)
let summary60: ([Reminder], Date) -> WorkSummaryMode = { WorkSummaryMode.resolve($0, enabled: true, now: $1, calendar: c) }
check(WorkSummaryMode.body == "Есть невыполненные рабочие задачи", "60: exact generic summary body")
check(WorkSummaryMode.interval == 3600 && WorkSummaryMode.threadID != NotificationGrouping.threadID && WorkSummaryMode.requestID == "nezabyla.work-hourly-summary", "60: hourly independent identifier")
check(summary60([], summaryNow60) == .off, "60: no work summary when nothing is due")
check(summary60([personal58], summaryNow60) == .off, "60: personal tasks cannot start work summary")
check(summary60([future60], summaryNow60) == .waiting(dt(28,19)), "60: future task gets one follow-up one hour after its scheduled time")
check(!WorkSummaryMode.hasOpen([future60], now: summaryNow60, calendar: c), "60: future day is not actionable")
var laterToday60 = future60; laterToday60.start = dt(27,18)
check(summary60([laterToday60], summaryNow60) == .repeating, "60: today's task is actionable even before its selected hour")
check(summary60([work60, workOther60, personal58], summaryNow60) == .repeating, "60: all current work collapses to a single repeat")
check(WorkSummaryMode.resolve([work60], enabled: false, now: summaryNow60, calendar: c) == .off, "60: summary setting turns off only this service")
check(work60.applyAction(due: work60.start, now: summaryNow60, snooze: false, calendar: c), "60: complete first work task")
check(summary60([work60, workOther60], summaryNow60) == .repeating, "60: one unfinished work task keeps repeat active")
check(workOther60.applyAction(due: workOther60.start, now: summaryNow60, snooze: false, calendar: c), "60: complete final work task")
check(summary60([work60, workOther60], summaryNow60) == .off, "60: completing all cancels work repeat")
check(summary60([work60, workOther60, future60], summaryNow60) == .waiting(dt(28,19)), "60: completed current does not cancel future due signal")
check(work60.restoreCompletion(work60.key(work60.start), now: summaryNow60, calendar: c), "60: restoring a due task")
check(summary60([work60], summaryNow60) == .repeating, "60: restore resumes work summary")
check(!work60.sendsNotifications && Planner.plan([work60], now: summaryNow60, calendar: c).isEmpty, "60: work still never gets individual alerts")
check(StackRefreshMode.resolve([work60], enabled: true, now: summaryNow60, nextFire: nil, calendar: c) == .off, "60: personal heartbeat never includes work")
var personal60 = Reminder(); personal60.title = "Личное"; personal60.start = dt(28,10)
let personalPlan60 = Planner.plan([personal60], now: summaryNow60, calendar: c)
check(!personalPlan60.isEmpty && Planner.plan([work60,personal60], now: summaryNow60, calendar: c) == personalPlan60, "60: actual personal pending queue unaffected")
check(work60.moveWorkToTomorrow(work60.start, now: summaryNow60, calendar: c), "60: postpone active work")
check(summary60([work60], summaryNow60) == .waiting(dt(28,16)), "60: postponement stops repeat and waits for actual new deadline")
var disabled60 = workOther60; disabled60.completed = [:]; disabled60.enabled = false
check(summary60([disabled60], summaryNow60) == .off, "60: disabled work excluded")
var archived60 = workOther60; archived60.completed = [:]; archived60.archive()
check(summary60([archived60], summaryNow60) == .off, "60: archived work excluded")
var repeating60 = Reminder(); repeating60.workPreference = true; repeating60.rule = .daily; repeating60.start = dt(27, 15)
check(repeating60.skipOccurrence(repeating60.start, calendar: c), "60: skip today's recurring work")
check(summary60([repeating60], summaryNow60) == .waiting(dt(28,16)), "60: skipped current occurrence excluded")
var paused60 = Reminder(); paused60.workPreference = true; paused60.rule = .daily; paused60.start = dt(27,15)
paused60.pausedPeriods = [ReminderPause(from: dt(28,0), through: dt(28,23), calendar: c)]
check(summary60([paused60], summaryNow60) == .waiting(dt(27,17)), "60: planned future pause prevents an endless background repeat")
check(!WorkSummaryMode.hasOpen([paused60], now: dt(28,18), calendar: c), "60: paused work not actionable")
check(summary60([paused60], dt(28,18)) == .waiting(dt(29,16)), "60: pause excludes notification time")


// Build 65: priorities reserve near-term retries even with a crowded queue.
var med65 = Reminder()
med65.medication = true; med65.automaticRetry = true; med65.retryMinutes = 30
med65.title = "Принять таблетку"; med65.rule = .daily; med65.start = dt(27,8)
let now65 = dt(27,7,59)
let other65: [Reminder] = (0..<18).map { offset in
    var task = Reminder()
    task.title = "Дело \(offset)"
    task.start = dt(27,8).addingTimeInterval(Double(offset * 60))
    task.rule = .daily; task.automaticRetry = true
    return task
}
let busy65 = Planner.plan([med65] + other65, now: now65, calendar:c, limit:58)
check(busy65.count <= 58 && Set(busy65.map(\.id)).count == busy65.count, "65: busy queue stays within reserved capacity")
for i in 0...23 {
    check(busy65.contains { $0.reminderID == med65.id && $0.fire == med65.start.addingTimeInterval(Double(i * 1800)) }, "65: medication half-hour retry \(i) reserved")
}
check(other65.allSatisfy { task in busy65.contains { $0.reminderID == task.id && $0.fire == task.start } }, "65: other tasks keep first alerts")
med65.completed[med65.key(med65.start)] = dt(27,9)
check(!Planner.plan([med65] + other65, now:dt(27,9), calendar:c, limit:58).contains { $0.reminderID == med65.id && $0.occurrence == med65.start }, "65: completion stops every retry of that medication occurrence")
var urgent65 = Reminder()
urgent65.title = "Оплатить счёт"; urgent65.start = dt(27,8); urgent65.automaticRetry = true
urgent65.retryMinutes = 30; urgent65.priority = true
let dec65 = try! JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(urgent65))
check(dec65.priority && dec65.retryMinutes == 30, "65: optional priority persists without changing interval")
check(Planner.plan([urgent65] + other65, now:now65, calendar:c, limit:58).contains { $0.reminderID == urgent65.id && $0.fire == dt(27,14) }, "65: ordinary priority protects later retries")
check(NotificationGrouping.taskThreadID(med65.id) != NotificationGrouping.taskThreadID(urgent65.id), "65: task groups distinct")
check(med65.compactNotificationBody(at: 0, occurrence: med65.start, calendar:c) == "Пора принять лекарство.", "65: compact first dose text")
check(med65.compactNotificationBody(at: 1, occurrence: med65.start, calendar:c) == "Уже приняла?", "65: compact repeat dose text")
urgent65.setNote("Договор № 18", on: urgent65.start, calendar:c)
check(urgent65.compactNotificationBody(at: 0, occurrence: urgent65.start, calendar:c).contains("Договор № 18"), "65: compact text preserves notes")
check(SummaryInterval.hour.seconds == 3600 && SummaryInterval.twoHours.seconds == 7200, "65: independent summary interval choices")
check(StackRefreshMode.resolve([urgent65], enabled: true, now: dt(27,7), nextFire: refreshDue, calendar:c, interval:3600) == .waiting(dt(27,9)), "65: personal hourly first follow-up")
check(StackRefreshMode.offlineDates(first: dt(27,9), interval: 3600) == [dt(27,9),dt(27,10),dt(27,11),dt(27,12)], "65: four offline follow-ups instead of one")
check(WorkSummaryMode.resolve([future60], enabled: true, now: summaryNow60, calendar:c, repeatInterval:7200) == .waiting(dt(28,20)), "65: independent custom work interval")

let distant65: [Reminder] = (0..<70).map { offset in
    var task = Reminder()
    task.title = "Будущее \(offset)"
    task.start = dt(27,8).addingTimeInterval(Double((offset + 2) * 86400))
    return task
}
let congested65 = Planner.plan([urgent65] + distant65, now:now65, calendar:c, limit:58)
check(congested65.contains { $0.reminderID == urgent65.id && $0.fire == dt(27,14) }, "65: distant alerts never crowd out active priority")

 
// Build 66: notification taps route by identifiers, not current UI or titles.
let route66 = NotificationDestination.resolve(identifier: WorkSummaryMode.requestID, title: "Работа", reminderID: nil, dueSeconds: nil)
check(route66 == .work, "66: work summary opens Work")
check(NotificationDestination.resolve(identifier: "legacy", title: "Не забыла? · Работа", reminderID: nil, dueSeconds: nil) == .work, "66: legacy work alert opens Work")
for id in StackRefreshMode.requestIDs {
    check(NotificationDestination.resolve(identifier: id, title: "Осталось дел: 2", reminderID: nil, dueSeconds: nil) == .personalSummary, "66: all personal summary variants route")
}
check(NotificationDestination.resolve(identifier: "nezabyla.sound-test", title: "", reminderID: nil, dueSeconds: nil) == .settings, "66: test notification opens settings")
var task66 = Reminder(); task66.title = "Дело"; task66.start = dt(26,8); task66.rule = .daily
let due66 = task66.start
let routeTask66 = NotificationDestination.resolve(identifier: "task", title: task66.title, reminderID: task66.id.uuidString, dueSeconds: due66.timeIntervalSince1970)
check(routeTask66 == .reminder(task66.id, due66), "66: individual tap preserves exact occurrence")
check(NotificationDestination.exactEntry([task66], id: task66.id, due: due66, now: dt(27,10), calendar: c)?.due == due66, "66: selects older open occurrence rather than today's newer one")
check(NotificationDestination.exactEntry([], id: task66.id, due: due66, now: dt(27,10), calendar: c) == nil, "66: deleted reminder is not recreated")
check(NotificationDestination.resolve(identifier: "unknown", title: "", reminderID: "bad", dueSeconds: nil) == nil, "66: unknown alert does not navigate")
task66.completed[task66.key(due66)] = dt(26,10)
check(NotificationDestination.exactEntry([task66], id: task66.id, due: due66, now: dt(27,10), calendar: c)?.completed == true, "66: completed original occurrence remains read-only")
check(StackRefreshMode.openEntries([task66], now: dt(27,10), calendar: c).first?.due == dt(27,8), "66: summary selects only open due entries")
var med66 = Reminder(); med66.start = dt(26,8); med66.rule = .daily; med66.medication = true
check(NotificationDestination.exactEntry([med66], id: med66.id, due: med66.start, now: dt(27,10), calendar: c) == nil, "66: stale medication alert cannot select today's dose")
check(NotificationNavigationRequest(destination: .work).id != NotificationNavigationRequest(destination: .work).id, "66: repeated taps each have a new identity")
