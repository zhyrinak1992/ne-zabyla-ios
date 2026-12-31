import Foundation

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case once, daily, weekdays, selected, monthly, halfYearly, yearly, days, weeks, months
    var id: String { rawValue }
    var label: String { switch self {
    case .once: return "Без повтора"
    case .daily: return "Каждый день"
    case .weekdays: return "По будням"
    case .selected: return "По дням недели"
    case .monthly: return "Раз в месяц"
    case .halfYearly: return "Раз в полгода"
    case .yearly: return "Раз в год"
    case .days: return "Через несколько дней"
    case .weeks: return "Через несколько недель"
    case .months: return "Через несколько месяцев"
    } }
}
struct ClockTime: Codable, Equatable {
    var hour: Int; var minute: Int
    init(_ date: Date, calendar: Calendar = .current) { hour = calendar.component(.hour, from: date); minute = calendar.component(.minute, from: date) }
    var label: String { String(format: "%02d:%02d", hour, minute) }
    func date(calendar: Calendar = .current) -> Date { calendar.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date() }
}
enum SnoozeChoice: String, CaseIterable {
    case five = "SNOOZE_5"
    case ten = "SNOOZE"
    case fifteen = "SNOOZE_15"
    case thirty = "SNOOZE_30"
    case hour = "SNOOZE_60"
    var minutes: Int {
        switch self {
        case .five: return 5
        case .ten: return 10
        case .fifteen: return 15
        case .thirty: return 30
        case .hour: return 60
        }
    }
    var title: String {
        switch self {
        case .five: return "Через 5 минут"
        case .ten: return "Через 10 минут"
        case .fifteen: return "Через 15 минут"
        case .thirty: return "Через 30 минут"
        case .hour: return "Через 1 час"
        }
    }
    static func choices(medication: Bool) -> [Self] {
        medication ? [.ten, .five, .fifteen, .thirty, .hour] : [.ten, .thirty, .hour]
    }
}
enum DeferChoice: String, CaseIterable {
    case evening = "EVENING"
    var title: String {
        switch self {
        case .evening: return "Вечером в 19:00"
        case .tomorrow: return "Завтра"
        case .tomorrowMorning: return "Завтра утром"
        }
    }
    case tomorrow = "TOMORROW"
    case tomorrowMorning = "TOMORROW_MORNING"
    func date(from now: Date, due: Date, calendar c: Calendar = .current) -> Date? {
        guard let day = c.date(byAdding: .day, value: 1, to: c.startOfDay(for: now)) else { return nil }
        if self == .evening {
            if let today = c.date(bySettingHour: 19, minute: 0, second: 0, of: now), today > now { return today }
            return c.date(bySettingHour: 19, minute: 0, second: 0, of: day)
        }
        let clock = ClockTime(due, calendar: c)
        return c.date(bySettingHour: self == .tomorrowMorning ? 9 : clock.hour,
                      minute: self == .tomorrowMorning ? 0 : clock.minute, second: 0, of: day)
    }
}
enum ReminderIcon: String, CaseIterable, Identifiable {
    case medicine, work, shopping, phone, money, health, home, gift, car, travel, food, pet, calendar, other
    var id: String { rawValue }
    var name: String {
        switch self {
        case .medicine: return "Лекарства"
        case .work: return "Работа"
        case .shopping: return "Покупки"
        case .phone: return "Звонки"
        case .money: return "Финансы"
        case .health: return "Здоровье"
        case .home: return "Дом"
        case .gift: return "Праздники"
        case .car: return "Автомобиль"
        case .travel: return "Поездки"
        case .food: return "Еда"
        case .pet: return "Питомцы"
        case .calendar: return "События"
        case .other: return "Прочее"
        }
    }
    var symbol: String {
        switch self {
        case .medicine: return "pill"
        case .work: return "list.clipboard"
        case .shopping: return "bag"
        case .phone: return "phone"
        case .money: return "wallet.pass"
        case .health: return "stethoscope"
        case .home: return "house"
        case .gift: return "gift"
        case .car: return "car"
        case .travel: return "airplane"
        case .food: return "fork.knife"
        case .pet: return "pawprint"
        case .calendar: return "calendar"
        case .other: return "bell"
        }
    }
    static func infer(title: String, medication: Bool) -> Self {
        if medication { return .medicine }
        let normalized = title.lowercased().replacingOccurrences(of: "ё", with: "е")
        let words = normalized.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        func has(_ prefixes: [String]) -> Bool {
            words.contains { word in prefixes.contains { word.hasPrefix($0) } }
        }
        // Intent verbs win over objects, e.g. "позвонить врачу" and "купить таблетки".
        if has(["позвон", "перезвон", "звонок", "звонить", "созвон", "набрать"]) { return .phone }
        if has(["оплат", "заплат", "погас", "платеж", "кредит", "ипотек", "налог", "рассроч", "перевести"]) { return .money }
        if has(["куп", "покуп", "заказ", "приобр", "магазин", "забрать"]) { return .shopping }
        if has(["поздрав", "подар", "юбиле"]) || normalized.contains("день рождения") { return .gift }
        if has(["таблет", "лекарств", "витамин", "пароксетин", "антидепрессант"]) { return .medicine }
        if has(["врач", "доктор", "анализ", "обслед", "стоматолог", "поликлиник", "узи"]) { return .health }
        if has(["заправ", "техосмотр", "автомоб", "машин", "шиномонтаж", "осаго"]) { return .car }
        if has(["питом", "собак", "кошк", "ветеринар", "кот", "выгул"]) { return .pet }
        if has(["уборк", "убрат", "стир", "пости", "помы", "полить", "цветы", "пылесос"]) { return .home }
        if has(["рейс", "самолет", "поездк", "путешеств", "аэропорт", "билет"]) { return .travel }
        if has(["готовить", "приготов", "обед", "ужин", "завтрак", "рецепт"]) { return .food }
        if has(["провер", "отчет", "документ", "работ", "сверк", "счет", "накладн", "рнкарт"]) || words.contains("рн") { return .work }
        if has(["встреч", "мероприят", "запись", "событи"]) { return .calendar }
        return .other
    }
}
// Calendar-day identity is independent of notification time and uses the
// user's local timezone, with Gregorian dates matching the Russian calendar.
enum LocalDay {
    static func key(_ date: Date, calendar c: Calendar = .current) -> String {
        var g = Calendar(identifier: .gregorian)
        g.timeZone = c.timeZone
        let d = g.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }
}
struct ReminderPause: Codable, Equatable, Identifiable {
    var id = UUID()
    let first: String
    let last: String
    init(from: Date, through: Date, calendar c: Calendar = .current) {
        let a = LocalDay.key(from, calendar: c), b = LocalDay.key(through, calendar: c)
        first = min(a, b); last = max(a, b)
    }
    func contains(_ day: String) -> Bool { first <= day && day <= last }
    var caption: String { first == last ? first : first + " — " + last }
}

// Federal holidays (Labour Code Art. 112), plus the official 2027
// five-day-week holiday stretches under Government Resolution 1187 (17.09.2026).
// Future annual transfers are intentionally not predicted.
enum RussianHolidays {
    static func name(on date: Date, calendar c: Calendar = .current) -> String? {
        let k = LocalDay.key(date, calendar: c)
        let md = String(k.suffix(5))
        switch md {
        case "01-07": return "Рождество Христово"
        case "01-01", "01-02", "01-03", "01-04", "01-05", "01-06", "01-08": return "Новогодние каникулы"
        case "02-23": return "День защитника Отечества"
        case "03-08": return "Международный женский день"
        case "05-01": return "Праздник Весны и Труда"
        case "05-09": return "День Победы"
        case "06-12": return "День России"
        case "11-04": return "День народного единства"
        default: break
        }
        switch k {
        case "2026-12-31", "2027-01-09", "2027-01-10", "2027-12-31": return "Новогодние каникулы"
        case "2027-02-21", "2027-02-22": return "Выходные · День защитника Отечества"
        case "2027-03-06", "2027-03-07": return "Выходные · 8 Марта"
        case "2027-05-02", "2027-05-03": return "Майские праздники"
        case "2027-05-08", "2027-05-10": return "Выходные · День Победы"
        case "2027-06-13", "2027-06-14": return "Выходные · День России"
        case "2027-11-05", "2027-11-06", "2027-11-07": return "Выходные · День народного единства"
        default: return nil
        }
    }
    static func isTransferredWorkday(_ date: Date, calendar c: Calendar = .current) -> Bool {
        LocalDay.key(date, calendar: c) == "2027-02-20"
    }
}

struct Reminder: Codable, Identifiable {
    var id = UUID()
    var title = ""
    // Missing on all earlier builds: their reminders remain personal.
    var workPreference: Bool? = nil
    var isWork: Bool { workPreference == true }
    // Work never creates individual alerts. Its optional hourly summary is separate.
    var sendsNotifications: Bool { !isWork }
    var workNote: String? = nil
    // Generic reminder linked to a note; its title never contains note content.
    var noteLinkPreference: Bool? = nil
    // Missing or unknown values use automatic selection; old records decode unchanged.
    var iconPreference: String? = nil
    var chosenIcon: ReminderIcon? {
        get { iconPreference.flatMap(ReminderIcon.init(rawValue:)) }
        set { iconPreference = newValue?.rawValue }
    }
    var resolvedIcon: ReminderIcon { chosenIcon ?? ReminderIcon.infer(title: title, medication: medication) }
    var repeatCaption: String {
        switch rule {
        case .once: return "Разовое напоминание"
        case .days: return interval == 1 ? "Каждый день" : "Каждые \(interval) дн."
        case .weeks: return interval == 1 ? "Каждую неделю" : "Каждые \(interval) нед."
        case .months: return interval == 1 ? "Раз в месяц" : "Каждые \(interval) мес."
        case .selected: return days.compactMap { Self.names[$0] }.joined(separator: ", ")
        default: return rule.label
        }
    }
    var start = Date().addingTimeInterval(3600)
    var rule: RepeatRule = .once
    var interval = 2
    var weekdays = [2,3,4,5,6]
    var customTimes: [Int:ClockTime] = [:]
    var medication = false
    // Decode the retired experiment's optional field only for migration.
    var nativeMirrorPreference: Bool? = nil
    @discardableResult
    mutating func retireNativeMirror() -> Bool {
        guard nativeMirrorPreference != nil else { return false }
        // Keep the effective single-alert behavior for former screen-mode tasks.
        if nativeMirrorPreference == true { automaticRetryPreference = false }
        nativeMirrorPreference = nil
        return true
    }
    var vary = false
    // Optional on disk: older reminders decode unchanged; medication is always
    // protected when automatic retries are enabled.
    var priorityPreference: Bool? = nil
    var priority: Bool {
        get { medication || priorityPreference == true }
        set { priorityPreference = newValue }
    }
    // Optional on disk for backward compatibility: missing in older versions
    // means the previously universal retry behavior. New tasks default to off.
    var automaticRetryPreference: Bool? = false
    var automaticRetry: Bool {
        get { automaticRetryPreference ?? true }
        set { automaticRetryPreference = newValue }
    }
    // Optional persisted field: existing reminders keep their original 10-minute interval.
    static let retryDefaultKey = "notifications.defaultRetryMinutes"
    static let retryRange = 1...1440
    var retryMinutesPreference: Int? = nil
    var retryMinutes: Int {
        get { Self.validRetryMinutes(retryMinutesPreference ?? 10) }
        set { retryMinutesPreference = Self.validRetryMinutes(newValue) }
    }
    static func validRetryMinutes(_ value: Int) -> Int {
        retryRange.contains(value) ? value : 10
    }
    var enabled = true
    var archivedPreference: Bool? = nil
    var archived: Bool { archivedPreference == true }
    var skippedOccurrenceKeys: Set<String>? = nil
    // Optional fields preserve all previously saved reminders.
    var dateNotes: [String:String]? = nil
    var pausedPeriods: [ReminderPause]? = nil
    var skipHolidaysPreference: Bool? = nil
    var skipHolidays: Bool {
        get { skipHolidaysPreference == true }
        set { skipHolidaysPreference = newValue }
    }
    func note(on day: Date, calendar c: Calendar = .current) -> String {
        dateNotes?[LocalDay.key(day, calendar: c)] ?? ""
    }
    mutating func setNote(_ text: String, on day: Date, calendar c: Calendar = .current) {
        let k = LocalDay.key(day, calendar: c)
        var notes = dateNotes ?? [:]
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty { notes.removeValue(forKey: k) } else { notes[k] = text }
        dateNotes = notes
    }
    func isSuspended(on day: Date, calendar c: Calendar = .current) -> Bool {
        // Never introduce automatic pauses for medication or one-off tasks.
        guard !medication, rule != .once else { return false }
        let k = LocalDay.key(day, calendar: c)
        return (pausedPeriods ?? []).contains { $0.contains(k) } ||
            (skipHolidays && RussianHolidays.name(on: day, calendar: c) != nil)
    }
    func isSkipped(_ due: Date, calendar c: Calendar = .current) -> Bool {
        (skippedOccurrenceKeys ?? []).contains(key(due)) || isSuspended(on: due, calendar: c)
    }
    func allowedSnooze(_ anchor: Date, calendar c: Calendar = .current) -> Date? {
        var candidate = anchor
        for _ in 0...366 {
            if !isSuspended(on: candidate, calendar: c) { return candidate }
            guard let next = c.date(byAdding: .day, value: 1, to: candidate) else { return nil }
            candidate = next
        }
        return nil
    }
    mutating func archive() {
        archivedPreference = true
        enabled = false
        snoozed.removeAll()
    }
    mutating func skipOccurrence(_ due: Date, calendar c: Calendar = .current) -> Bool {
        guard !archived, enabled, rule != .once, completed[key(due)] == nil, !isSkipped(due, calendar: c),
              occurrences(from: due.addingTimeInterval(-1), through: due.addingTimeInterval(1), calendar: c).contains(where: { key($0) == key(due) }) else { return false }
        var skipped = skippedOccurrenceKeys ?? []
        skipped.insert(key(due))
        skippedOccurrenceKeys = skipped
        let occurrenceKey = key(due)
        occurrenceMoves?.removeValue(forKey: occurrenceKey)
        snoozed.removeValue(forKey: key(due))
        return true
    }
    var completed: [String:Date] = [:]
    // Hidden history remains completed for scheduling, so deletion cannot revive a task.
    var hiddenCompletionKeys: Set<String>? = nil
    var completedDisplayDates: [String:Date]? = nil
    var visibleCompletions: [String:Date] {
        completed.filter { !(hiddenCompletionKeys ?? []).contains($0.key) }
    }
    mutating func hideCompletion(_ k: String) -> Bool {
        guard visibleCompletions[k] != nil else { return false }
        var hidden = hiddenCompletionKeys ?? []
        hidden.insert(k)
        hiddenCompletionKeys = hidden
        return true
    }
    func canRestoreCompletion(_ k: String, now: Date, calendar c: Calendar = .current) -> Bool {
        guard enabled, visibleCompletions[k] != nil, let seconds = Double(k) else { return false }
        let due = Date(timeIntervalSince1970: seconds)
        guard (movedDate(due) <= now || (isWork && c.isDate(displayDate(due, calendar: c), inSameDayAs: now))), !isSkipped(due, calendar: c), occurrences(from: due.addingTimeInterval(-1), through: due.addingTimeInterval(1), calendar: c).contains(where: { key($0) == k }) else { return false }
        if medication {
            return occurrences(from: c.startOfDay(for: start), through: now, calendar: c).last.map { key($0) } == k
        }
        return true
    }
    mutating func restoreCompletion(_ k: String, now: Date, calendar c: Calendar = .current) -> Bool {
        guard canRestoreCompletion(k, now: now, calendar: c) else { return false }
        completed.removeValue(forKey: k)
        completedDisplayDates?.removeValue(forKey: k)
        // Explicit restoration asks for a fresh alert even if automatic retries are disabled.
        if isWork {
            // Work has no individual alert: undo restores its original occurrence without a snooze.
            snoozed.removeValue(forKey: k)
        } else {
            snoozed[k] = now.addingTimeInterval(5)
        }
        return true
    }
    var snoozed: [String:Date] = [:]
    // Manual exceptions retain the original recurrence key, including date notes.
    // Optional for seamless decoding of all previous versions.
    var occurrenceMoves: [String:Date]? = nil
    func movedDate(_ due: Date) -> Date { medication ? due : (occurrenceMoves?[key(due)] ?? due) }
    func matchesOccurrence(_ due: Date, calendar c: Calendar = .current) -> Bool {
        occurrences(from: due.addingTimeInterval(-1), through: due.addingTimeInterval(1), calendar: c).contains { key($0) == key(due) }
    }
    @discardableResult
    mutating func moveOccurrence(_ due: Date, to target: Date, now: Date, calendar c: Calendar = .current) -> Bool {
        let k = key(due)
        guard !medication, rule != .once, completed[k] == nil, !isSkipped(due, calendar: c),
              matchesOccurrence(due, calendar: c), target > now, !isSuspended(on: target, calendar: c) else { return false }
        var moves = occurrenceMoves ?? [:]
        if target == due { moves.removeValue(forKey: k) } else { moves[k] = target }
        occurrenceMoves = moves
        snoozed.removeValue(forKey: k)
        return true
    }
    // A moved occurrence can be visible even before its original scheduled date.
    func occurrenceCandidates(from: Date, through: Date, calendar c: Calendar = .current) -> [Date] {
        var dates = Set(occurrences(from: from, through: through, calendar: c))
        if !medication {
            for (k, target) in occurrenceMoves ?? [:] where target <= through {
                guard let stamp = Double(k) else { continue }
                let due = Date(timeIntervalSince1970: stamp)
                if matchesOccurrence(due, calendar: c) { dates.insert(due) }
            }
        }
        return dates.sorted()
    }
    static let dayOrder = [2,3,4,5,6,7,1]
    static let names = [1:"вс",2:"пн",3:"вт",4:"ср",5:"чт",6:"пт",7:"сб"]
    var days: [Int] { switch rule { case .daily: return Self.dayOrder; case .weekdays: return [2,3,4,5,6]; case .selected: return Self.dayOrder.filter { weekdays.contains($0) }; default: return [] } }
    var summary: String {
        let t = ClockTime(start).label
        if !days.isEmpty {
            let groups = Dictionary(grouping: days) { customTimes[$0]?.label ?? t }
            if groups.count == 1 { return "\(rule == .selected ? days.compactMap { Self.names[$0] }.joined(separator: ", ") : rule.label) в \(groups.keys.first ?? t)" }
            return groups.sorted { (Self.dayOrder.firstIndex(of: $0.value[0]) ?? 0) < (Self.dayOrder.firstIndex(of: $1.value[0]) ?? 0) }.map { time, ds in
                let label = ds == [2,3,4,5,6] ? "По будням" : ds == [7,1] ? "по выходным" : ds.compactMap { Self.names[$0] }.joined(separator: ", ")
                return "\(label) в \(time)"
            }.joined(separator: ", ")
        }
        switch rule { case .once: return start.formatted(date: .abbreviated, time: .shortened); case .monthly: return "Ежемесячно, \(Calendar.current.component(.day, from: start))-го в \(t)"; case .halfYearly: return "Раз в полгода, \(Calendar.current.component(.day, from: start))-го в \(t)"; case .months: return "Каждые \(interval) мес., \(Calendar.current.component(.day, from: start))-го в \(t)"; case .yearly: return "Ежегодно, \(start.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "ru_RU")))) в \(t)"; case .days: return interval == 1 ? "Каждый день в \(t)" : "Каждые \(interval) дн. в \(t)"; case .weeks: return interval == 1 ? "Каждую неделю в \(t)" : "Каждые \(interval) нед. в \(t)"; default: return "\(rule.label) в \(t)" }
    }
    func key(_ date: Date) -> String { String(Int(date.timeIntervalSince1970.rounded())) }
    func occurrences(from: Date, through: Date, calendar c: Calendar = .current) -> [Date] {
        guard enabled, !archived, through >= from else { return [] }
        let a = c.startOfDay(for: start)
        if rule == .once { return start >= from && start <= through ? [start] : [] }
        var d = max(a, c.startOfDay(for: from)); let end = c.startOfDay(for: through)
        var result: [Date] = []
        while d <= end {
            let w = c.component(.weekday, from: d)
            let delta = c.dateComponents([.day], from: a, to: d).day ?? 0
            let match: Bool
            switch rule {
            case .once: match = false
            case .daily: match = true
            case .weekdays: match = (2...6).contains(w)
            case .selected: match = weekdays.contains(w)
            case .monthly:
                let original = c.component(.day, from: start)
                let last = c.range(of: .day, in: .month, for: d)?.count ?? 31
                match = c.component(.day, from: d) == (isWork ? min(original, last) : original)
            case .halfYearly, .months:
                let firstMonth = c.dateInterval(of: .month, for: a)?.start ?? a
                let currentMonth = c.dateInterval(of: .month, for: d)?.start ?? d
                let elapsedMonths = c.dateComponents([.month], from: firstMonth, to: currentMonth).month ?? 0
                let step = rule == .halfYearly ? 6 : max(1, interval)
                let originalDay = c.component(.day, from: start)
                let lastDay = c.range(of: .day, in: .month, for: d)?.count ?? 31
                match = elapsedMonths % step == 0 && c.component(.day, from: d) == min(originalDay, lastDay)
            case .yearly:
                let original = c.dateComponents([.month, .day], from: start)
                let current = c.dateComponents([.month, .day], from: d)
                // February 29 is observed on February 28 in non-leap years.
                let lastDay = c.range(of: .day, in: .month, for: d)?.count ?? 31
                match = current.month == original.month && current.day == min(original.day ?? 1, lastDay)
            case .days: match = delta % max(1, interval) == 0
            case .weeks: match = delta % (7 * max(1, interval)) == 0
            }
            if match {
                let t = days.contains(w) ? (customTimes[w] ?? ClockTime(start, calendar: c)) : ClockTime(start, calendar: c)
                if let due = c.date(bySettingHour: t.hour, minute: t.minute, second: 0, of: d), c.isDate(due, inSameDayAs: d), due >= from, due <= through { result.append(due) }
            }
            guard let next = c.date(byAdding: .day, value: 1, to: d), next > d else { break }; d = next
        }
        return result
    }
    // Cross-day postponement changes the displayed due date without moving
    // the underlying recurrence or its completion identity.
    func displayDate(_ due: Date, calendar c: Calendar = .current) -> Date {
        if let saved = completedDisplayDates?[key(due)], completed[key(due)] != nil { return saved }
        guard !medication else { return due }
        let base = movedDate(due)
        if let saved = snoozed[key(due)], let anchor = allowedSnooze(saved, calendar: c), !c.isDate(anchor, inSameDayAs: base) { return anchor }
        return base == due ? due : (allowedSnooze(base, calendar: c) ?? base)
    }
    func displayedOccurrences(from: Date, through: Date, calendar c: Calendar = .current) -> [Date] {
        let dates = occurrenceCandidates(from: min(from, c.startOfDay(for: start)), through: through, calendar: c)
        return dates.filter {
            let display = displayDate($0, calendar: c)
            return (completed[key($0)] != nil || !isSkipped($0, calendar: c)) && display >= from && display <= through
        }.sorted { displayDate($0, calendar: c) < displayDate($1, calendar: c) }
    }
    // Only the most recent medication occurrence can be marked. Older
    // ordinary occurrences remain independently open until completed.
    func openOccurrences(at now: Date, calendar c: Calendar = .current) -> [Date] {
        let dates = occurrenceCandidates(from: c.startOfDay(for: start), through: now, calendar: c)
        if isSuspended(on: now, calendar: c) { return [] }
        if medication { return dates.suffix(1).filter { completed[key($0)] == nil && !isSkipped($0, calendar: c) } }
        return dates.filter { completed[key($0)] == nil && !isSkipped($0, calendar: c) && displayDate($0, calendar: c) <= now }
            .sorted { displayDate($0, calendar: c) < displayDate($1, calendar: c) }
    }
    @discardableResult
    mutating func deferOccurrence(due: Date, now: Date, choice: DeferChoice, sourceFire: Date? = nil, calendar c: Calendar = .current) -> Bool {
        guard !medication, let requested = choice.date(from: now, due: due, calendar: c), let target = allowedSnooze(requested, calendar: c), target > now,
              openOccurrences(at: now, calendar: c).contains(due) else { return false }
        let k = key(due)
        if let sourceFire, let anchor = snoozed[k] ?? occurrenceMoves?[k], sourceFire.addingTimeInterval(1) < anchor { return false }
        if rule == .once {
            // A one-time task is actually moved: its editor and all sections show the new date.
            start = target
            snoozed.removeValue(forKey: k)
        } else {
            // Only this occurrence is delayed. Future regular dates stay anchored.
            snoozed[k] = target
        }
        return true
    }
    // A work task can be postponed before its scheduled hour as well as after
    // it becomes overdue. Tomorrow is a calendar day, not "24 hours later".
    @discardableResult
    mutating func moveWorkToTomorrow(_ due: Date, now: Date, calendar c: Calendar = .current) -> Bool {
        guard canCompleteWork(due, now: now, calendar: c),
              let tomorrow = c.date(byAdding: .day, value: 1, to: c.startOfDay(for: now)) else { return false }
        let currentDate = displayDate(due, calendar: c)
        let clock = ClockTime(currentDate, calendar: c)
        guard let target = c.date(bySettingHour: clock.hour, minute: clock.minute, second: 0, of: tomorrow),
              c.isDate(target, inSameDayAs: tomorrow), target > now,
              !isSuspended(on: target, calendar: c) else { return false }
        if rule != .once {
            return moveOccurrence(due, to: target, now: now, calendar: c)
        }
        // A one-off has no future recurrence: move its actual date and keep
        // the date-specific note with it. Preserve any existing target note.
        let oldKey = LocalDay.key(due, calendar: c)
        let newKey = LocalDay.key(target, calendar: c)
        if var notes = dateNotes, let oldNote = notes.removeValue(forKey: oldKey) {
            if let existing = notes[newKey], !existing.isEmpty, existing != oldNote {
                notes[newKey] = oldNote + "\n" + existing
            } else { notes[newKey] = oldNote }
            dateNotes = notes
        }
        let occurrenceKey = key(due)
        start = target
        snoozed.removeValue(forKey: occurrenceKey)
        occurrenceMoves?.removeValue(forKey: occurrenceKey)
        return true
    }
    func canCompleteWork(_ due: Date, now: Date, calendar c: Calendar = .current) -> Bool {
        guard isWork, !medication, enabled, !archived, completed[key(due)] == nil,
              !isSkipped(due, calendar: c), !isSuspended(on: now, calendar: c),
              matchesOccurrence(due, calendar: c) else { return false }
        let display = displayDate(due, calendar: c)
        return display <= now || c.isDate(display, inSameDayAs: now)
    }
    @discardableResult
    mutating func applyAction(due: Date, now: Date, snooze: Bool, sourceFire: Date? = nil, snoozeChoice: SnoozeChoice = .ten, calendar c: Calendar = .current) -> Bool {
        let k = key(due)
        let earlyWork = !snooze && sourceFire == nil && canCompleteWork(due, now: now, calendar: c)
        guard enabled, !archived, !isSkipped(due, calendar: c), !isSuspended(on: now, calendar: c), (movedDate(due) <= now || earlyWork), completed[k] == nil,
              occurrences(from: due.addingTimeInterval(-1), through: due.addingTimeInterval(1), calendar: c).contains(where: { key($0) == k }) else { return false }
        if let moved = occurrenceMoves?[k], !medication {
            guard displayDate(due, calendar: c) <= now || earlyWork else { return false }
            if let sourceFire, sourceFire.addingTimeInterval(1) < moved { return false }
        }
        if isWork, !snooze, sourceFire == nil, !canCompleteWork(due, now: now, calendar: c) { return false }
        if medication, openOccurrences(at: now, calendar: c).last.map({ key($0) }) != k { return false }
        if !medication, let sourceFire, let anchor = snoozed[k],
           !c.isDate(anchor, inSameDayAs: due), sourceFire.addingTimeInterval(1) < anchor { return false }
        if snooze {
            // A second tap from an old delivered notification must not move
            // an already-snoozed occurrence again. In-app actions are explicit.
            if let sourceFire, let anchor = snoozed[k] ?? occurrenceMoves?[k], sourceFire.addingTimeInterval(1) < anchor { return false }
            guard let target = allowedSnooze(now.addingTimeInterval(Double(snoozeChoice.minutes) * 60), calendar: c) else { return false }
            snoozed[k] = target
        } else {
            let displayed = displayDate(due, calendar: c)
            if displayed != due {
                var dates = completedDisplayDates ?? [:]
                dates[k] = displayed
                completedDisplayDates = dates
            }
            completed[k] = now
            snoozed.removeValue(forKey: k)
        }
        return true
    }
    func compactNotificationBody(at index: Int, occurrence: Date, calendar c: Calendar = .current) -> String {
        let prompt = medication ? (index > 0 ? "Уже приняла?" : "Пора принять лекарство.") :
            (index > 0 ? "Ещё не выполнено." : "Пора выполнить.")
        let details = [isWork ? (workNote ?? "") : "", note(on: occurrence, calendar: c)]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return ([prompt] + details).joined(separator: "\n")
    }
    func notificationBody(at index: Int, occurrence: Date, character: ReminderCharacter = .humorous, variant: Int? = nil, calendar c: Calendar = .current) -> String {
        let base = body(at: index, character: character, variant: variant)
        let details = [isWork ? (workNote ?? "") : "", note(on: occurrence, calendar: c)]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return ([base] + details).joined(separator: "\n")
    }
    func body(at index: Int, character: ReminderCharacter = .humorous, variant: Int? = nil) -> String {
        if !vary {
            return medication && index > 0 ? "\(title). Уже приняла?" : title
        }
        return "\(title). " + character.phrase(medication: medication, title: title, variant: variant ?? index)
    }
}
enum ReminderCharacter: String, CaseIterable, Identifiable {
    case gentle, caring, businesslike, humorous, cheeky
    static let preferenceKey = "notifications.character"
    var id: String { rawValue }
    var name: String {
        switch self {
        case .gentle: return "Нежный"
        case .caring: return "Заботливый"
        case .businesslike: return "Деловой"
        case .humorous: return "С юмором"
        case .cheeky: return "Дерзкий"
        }
    }
    var symbol: String {
        switch self {
        case .gentle: return "leaf"
        case .caring: return "heart"
        case .businesslike: return "list.clipboard"
        case .humorous: return "face.smiling"
        case .cheeky: return "bolt"
        }
    }
    static var selected: Self { load(from: .standard) }
    static func load(from defaults: UserDefaults) -> Self {
        Self(rawValue: defaults.string(forKey: preferenceKey) ?? "") ?? .humorous
    }
    func persist(to defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.preferenceKey)
    }
    // 20 openings × 20 questions, with a bijective interleaving so consecutive
    // variants differ in both parts. The exact original task is always retained.
    static let variantCount = 400
    func phrase(medication: Bool, title: String, variant: Int) -> String {
        var openings: [String]
        switch self {
        case .gentle: openings = ["Маленькое напоминание специально для тебя.", "Тихонько напоминаю.", "Ненадолго загляну к тебе.", "Нежное напоминание.", "Маленькая пауза для важного.", "Лёгкое напоминание.", "Минуточку внимания.", "Оставлю здесь напоминание.", "Тихий привет от твоего списка.", "Коротенькое напоминание.", "Без лишнего шума.", "Привет, я на минуточку.", "Нежно постучу в твоё расписание.", "Небольшая заметка на сегодня.", "Напомню совсем ненавязчиво.", "Одна маленькая остановка.", "Лёгкое касание расписания.", "С теплом напоминаю.", "На секундочку отвлеку.", "Тихонько сверимся."]
        case .caring: openings = ["Напомню, чтобы тебе не пришлось держать всё в голове.", "Минутка заботы о себе.", "Я рядом с твоим расписанием.", "Маленькая проверка.", "Давай сверимся с планом.", "Оставлю это здесь для удобства.", "Одно дело за раз.", "Пусть важное не затеряется.", "Минуточка для того, что важно.", "Напомню по-дружески.", "Можно свериться спокойно.", "Я подстрахую твою память.", "Без суеты, просто напоминание.", "Небольшая подсказка к плану.", "Не нужно помнить всё сразу.", "Короткая остановка среди дел.", "Держу это в твоём списке.", "Сверимся без спешки.", "Загляну на минутку.", "Напоминание на всякий случай."]
        case .businesslike: openings = ["Напоминание по расписанию.", "Проверка статуса.", "Уточнение по задаче.", "Запланированное напоминание.", "Краткая сверка.", "Контрольная отметка.", "Сведения о выполнении.", "Уточнение текущего статуса.", "Проверка по плану.", "Запрос отметки.", "Сверка расписания.", "Проверка исполнения.", "Напоминание о записи.", "Пункт текущего плана.", "Проверка записи.", "Статус по расписанию.", "Уведомление о задаче.", "Контроль по списку.", "Краткое уточнение.", "Запрос подтверждения."]
        case .humorous: openings = ["Галочка вышла на связь.", "Мне для протокола.", "Планёрка на одну минуту.", "Твой список передаёт привет.", "Минуточка, говорит расписание.", "Галочка интересуется новостями.", "Открываю рубрику «Ну как там?».", "Секретарь твоей памяти на связи.", "Сверка без бюрократии.", "Письмо из отдела важных мелочей.", "Напоминание без фанфар.", "У микрофона маленькая галочка.", "Список дел ненадолго ожил.", "На связи карманная напоминалка.", "У меня один короткий вопрос.", "В эфире минутка расписания.", "Галочка выглянула из списка.", "Доклад без презентации.", "Служба добрых напоминаний.", "Привет из календаря."]
        case .cheeky: openings = ["Так, коротко и по делу.", "Красивое завершение в планах.", "Минутка делового шика.", "Сверяемся, без церемоний.", "Ну что, маленькая перекличка.", "Выход галочки на сцену.", "Внимание, один важный пункт.", "Включаю режим «по существу».", "План на связи.", "Список вышел из-за кулис.", "Один вопрос, без долгих вступлений.", "Галочка в полной готовности.", "На связи маленькая галочка.", "Короткий выход на бис.", "Держим курс на галочку.", "Расписание просит слова.", "В эфире одна задачка.", "Минуточку, звезда списка.", "Сверка без лишних разговоров.", "Один пункт, одна галочка."]
        }
        if !medication, self == .humorous,
           title.localizedCaseInsensitiveContains("сплит"), title.localizedCaseInsensitiveContains("оплат") {
            openings[0] = "Сплит ждёт не комплиментов, а оплаты."
            openings[1] = "Сплит передавал привет."
            openings[2] = "Сплит вышел на связь."
            openings[3] = "Минутка финансового расписания."
            openings[4] = "Сплит в списке важных дел."
        }
        let questions = medication
            ? ["Уже приняла таблетку?", "Таблетка принята?", "Ты уже приняла таблетку?", "Проверишь, принята ли таблетка?", "Отметишь, если уже приняла таблетку?", "Приём таблетки уже состоялся?", "Можно отметить приём таблетки?", "Уточни, таблетку уже приняла?", "Подтверди, если таблетку уже приняла.", "Всё в порядке с отметкой о приёме таблетки?", "Уточни, принята ли таблетка.", "Можно поставить галочку за приём таблетки?", "Таблетку уже приняла?", "Приём таблетки уже подтверждён?", "Проверь, был ли приём таблетки.", "Уже можно подтвердить приём таблетки?", "Сверься, приняла ли таблетку.", "Проверим, была ли принята таблетка?", "Можешь отметить, если таблетка принята?", "Подскажи, таблетку уже приняла?"]
            : ["Уже готово?", "Получилось?", "Дело сделано?", "Уже можно отметить?", "Всё получилось с этим делом?", "Отметишь, если уже готово?", "Можно поставить галочку?", "Выполнено?", "Как продвигается это дело?", "Уже справилась?", "Получилось выполнить?", "Задача закрыта?", "Можно отметить выполнение?", "Есть отметка о выполнении?", "Уже закончила?", "Уже получилось сделать?", "Проверишь, всё ли готово?", "Этот пункт уже выполнен?", "Подтверди, если сделано.", "Готово к отметке?"]
        let position = max(0, variant) % Self.variantCount
        let opening = position % 20
        let question = (position / 20 + opening * 7) % 20
        return openings[opening] + " " + questions[question]
    }
}
enum DailyDelight {
    static let preferenceKey = "appearance.dailyDelight"
    static let phrases = [
        "Официально разрешаю выдохнуть. Ты умничка!",
        "Галочки расставлены. Можно немного побездельничать.",
        "Сегодня всё по плану. Как приятно!",
        "Дела закрыты, настроение открыто.",
        "Сегодняшний список официально сдался.",
        "Маленькая победа большого дня.",
        "Твой список дел сегодня отдыхает.",
        "Можно спокойно поставить точку на сегодняшних делах."
    ]
    static func message(for reminders: [Reminder], now: Date, calendar c: Calendar = .current) -> String? {
        let start = c.startOfDay(for: now)
        guard let tomorrow = c.date(byAdding: .day, value: 1, to: start) else { return nil }
        var count = 0
        for r in reminders where r.enabled {
            for due in r.displayedOccurrences(from: start, through: tomorrow.addingTimeInterval(-1), calendar: c) {
                count += 1
                guard r.displayDate(due, calendar: c) <= now, r.completed[r.key(due)] != nil else { return nil }
            }
        }
        guard count > 0 else { return nil }
        let ordinal = c.ordinality(of: .day, in: .era, for: start) ?? c.component(.day, from: start)
        return phrases[max(0, ordinal) % phrases.count]
    }
}
// Unscheduled thoughts are stored separately and never enter Planner.plan.
struct Thought: Codable, Identifiable, Equatable {
    var id = UUID()
    var text = ""
    var created = Date()
    var updated = Date()
    var cleanedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    func reminderDraft(now: Date = Date()) -> Reminder {
        var reminder = Reminder()
        // Reuse the note ID to prevent duplicate reminders after an interrupted transfer.
        reminder.id = id
        reminder.title = cleanedText
        reminder.start = now.addingTimeInterval(3600)
        return reminder
    }
}
struct ThoughtNotebook: Codable, Equatable {
    static let preferenceKey = "thoughts.v1"
    private(set) var notes: [Thought] = []
    var ordered: [Thought] {
        notes.sorted { $0.updated == $1.updated ? $0.id.uuidString < $1.id.uuidString : $0.updated > $1.updated }
    }
    @discardableResult
    mutating func upsert(_ draft: Thought, now: Date = Date()) -> Bool {
        guard !draft.cleanedText.isEmpty else { return false }
        var note = draft
        note.text = draft.cleanedText
        note.updated = now
        if let i = notes.firstIndex(where: { $0.id == note.id }) {
            note.created = notes[i].created
            notes[i] = note
        } else {
            note.created = now
            notes.append(note)
        }
        return true
    }
    mutating func remove(_ id: UUID) { notes.removeAll { $0.id == id } }
}
// A separate local shopping checklist; no scheduling or reminder identity.
struct ShoppingItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var purchased = false
}
struct ShoppingList: Codable, Equatable {
    static let preferenceKey = "shopping.v1"
    private(set) var items: [ShoppingItem] = []
    // Items are persisted in insertion order. Present the newest active entries first,
    // including existing lists, without changing their stored IDs or order.
    var pending: [ShoppingItem] { items.reversed().filter { !$0.purchased } }
    var purchased: [ShoppingItem] { items.filter { $0.purchased } }
    @discardableResult
    mutating func add(_ text: String) -> Bool {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return false }
        items.append(ShoppingItem(name: name))
        return true
    }
    @discardableResult
    mutating func rename(_ id: UUID, to text: String) -> Bool {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let i = items.firstIndex(where: { $0.id == id }) else { return false }
        items[i].name = name
        return true
    }
    @discardableResult
    mutating func toggle(_ id: UUID) -> Bool {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return false }
        items[i].purchased.toggle()
        return true
    }
    mutating func remove(_ id: UUID) { items.removeAll { $0.id == id } }
    mutating func clearPurchased() { items.removeAll { $0.purchased } }
}
// The stack heartbeat is independent from individual task retries.
enum SummaryInterval: Int, CaseIterable, Identifiable {
    case halfHour = 30, hour = 60, twoHours = 120, threeHours = 180
    var id: Int { rawValue }
    var seconds: TimeInterval { Double(rawValue * 60) }
    var label: String {
        switch self {
        case .halfHour: return "30 минут"
        case .hour: return "1 час"
        case .twoHours: return "2 часа"
        case .threeHours: return "3 часа"
        }
    }
    static let personalKey = "notifications.personalSummaryMinutes"
    static let workKey = "notifications.workSummaryMinutes"
    static func load(_ key: String, defaults: UserDefaults = .standard) -> Self {
        Self(rawValue: defaults.integer(forKey: key)) ?? .hour
    }
}
enum StackRefreshMode: Equatable {
    static let threadID = "nezabyla.personal-summary"
    static let requestID = "nezabyla.hourly-stack-refresh"
    static let offlineCount = 4
    static var requestIDs: [String] {
        [requestID] + (1...offlineCount).map { requestID + ".\($0)" }
    }
    static func offlineDates(first: Date, interval: TimeInterval) -> [Date] {
        (0..<offlineCount).map { first.addingTimeInterval(Double($0) * interval) }
    }
    case off
    case repeating
    case waiting(Date)
    static func openEntries(_ reminders: [Reminder], now: Date, calendar c: Calendar = .current) -> [CalendarReminderEntry] {
        reminders.compactMap { r in
            guard r.sendsNotifications, r.enabled, !r.archived,
                  let due = r.openOccurrences(at: now, calendar: c).last(where: {
                      (r.snoozed[r.key($0)] ?? r.displayDate($0, calendar: c)) <= now
                  }) else { return nil }
            return CalendarReminderEntry(reminder: r, due: due, date: r.displayDate(due, calendar: c))
        }
    }
    static func openTitles(_ reminders: [Reminder], now: Date, calendar c: Calendar = .current) -> [String] {
        openEntries(reminders, now: now, calendar: c).map { $0.reminder.title }
    }
    static func resolve(_ reminders: [Reminder], enabled: Bool, now: Date, nextFire: Date?, calendar c: Calendar = .current, interval: TimeInterval = 1800) -> Self {
        guard enabled else { return .off }
        let hasOpen = reminders.contains { r in
            guard r.sendsNotifications, r.enabled, !r.archived else { return false }
            return r.openOccurrences(at: now, calendar: c).contains { due in
                (r.snoozed[r.key(due)] ?? r.displayDate(due, calendar: c)) <= now
            }
        }
        if hasOpen { return .repeating }
        // A closed app cannot start a repeating timer on delivery of a local alert.
        // Reserve only one silent follow-up for the next planned real alert.
        if let nextFire, nextFire > now { return .waiting(nextFire.addingTimeInterval(interval)) }
        return .off
    }
}
// One generic Work summary, independent from personal alerts and task titles.
enum WorkSummaryMode: Equatable {
    static let requestID = "nezabyla.work-hourly-summary"
    static let threadID = "nezabyla.work-summary"
    static let body = "Есть невыполненные рабочие задачи"
    static let interval: TimeInterval = 3600
    case off
    case repeating
    case waiting(Date)

    private static func actionable(_ r: Reminder, at now: Date, calendar c: Calendar) -> Bool {
        guard r.isWork, !r.medication, r.enabled, !r.archived else { return false }
        let today = c.startOfDay(for: now)
        guard !r.isSuspended(on: now, calendar: c),
              let tomorrow = c.date(byAdding: .day, value: 1, to: today) else { return false }
        let dates = r.occurrenceCandidates(from: c.startOfDay(for: r.start), through: tomorrow.addingTimeInterval(-1), calendar: c)
        return dates.contains { due in
            guard r.completed[r.key(due)] == nil, !r.isSkipped(due, calendar: c) else { return false }
            let display = r.displayDate(due, calendar: c)
            let anchor = max(display, r.snoozed[r.key(due)] ?? display)
            return anchor < tomorrow
        }
    }

    static func hasOpen(_ reminders: [Reminder], now: Date, calendar c: Calendar = .current) -> Bool {
        reminders.contains { actionable($0, at: now, calendar: c) }
    }

    static func resolve(_ reminders: [Reminder], enabled: Bool, now: Date, calendar c: Calendar = .current, repeatInterval: TimeInterval = WorkSummaryMode.interval) -> Self {
        guard enabled else { return .off }
        let work = reminders.filter { $0.isWork && !$0.medication && $0.enabled && !$0.archived }
        let today = LocalDay.key(now, calendar: c)
        // A pending occurrence stays open until a user action, unless an encoded
        // future pause can hide it. Do not start an unbounded repeat in that case.
        if work.contains(where: {
            actionable($0, at: now, calendar: c) &&
                ($0.rule == .once || (!$0.skipHolidays && !($0.pausedPeriods ?? []).contains { $0.last >= today }))
        }) { return .repeating }

        // If no stable open occurrence exists, reserve just one aggregate alert.
        // Work is date-based: on the due day the task already qualifies, even before its selected hour.
        // iOS doesn't start the repeating cycle on local delivery while suspended.
        var next: Date?
        for r in work {
            let from = c.startOfDay(for: r.start)
            let horizon = c.date(byAdding: .day, value: 366, to: max(now, r.start)) ?? max(now, r.start)
            let occurrences = r.rule == .once ? [r.start] : r.occurrenceCandidates(from: from, through: horizon, calendar: c)
            for due in occurrences where r.completed[r.key(due)] == nil && !r.isSkipped(due, calendar: c) {
                let display = r.displayDate(due, calendar: c)
                let anchor = max(display, r.snoozed[r.key(due)] ?? display)
                let first = (c.startOfDay(for: anchor) <= c.startOfDay(for: now) ? now : anchor).addingTimeInterval(repeatInterval)
                guard let fire = r.allowedSnooze(first, calendar: c) else { continue }
                if next.map({ fire < $0 }) ?? true { next = fire }
            }
        }
        return next.map(Self.waiting) ?? .off
    }
}

// Navigation is independent of notification actions and the selected app tab.
enum NotificationDestination: Equatable {
    case work, personalSummary, reminder(UUID, Date), settings

    static func resolve(identifier: String, title: String, reminderID: String?, dueSeconds: Double?) -> Self? {
        if identifier == WorkSummaryMode.requestID || title == "Не забыла? · Работа" { return .work }
        if StackRefreshMode.requestIDs.contains(identifier) { return .personalSummary }
        if identifier == "nezabyla.sound-test" { return .settings }
        guard let raw = reminderID, let id = UUID(uuidString: raw),
              let seconds = dueSeconds, seconds.isFinite else { return nil }
        return .reminder(id, Date(timeIntervalSince1970: seconds))
    }

    // An old alert must never select a different occurrence, especially a dose.
    static func exactEntry(_ reminders: [Reminder], id: UUID, due: Date, now: Date, calendar c: Calendar = .current) -> CalendarReminderEntry? {
        guard let r = reminders.first(where: { $0.id == id }), !r.isWork,
              !(r.hiddenCompletionKeys ?? []).contains(r.key(due)) else { return nil }
        let completed = r.visibleCompletions[r.key(due)] != nil
        let stillOpen = r.openOccurrences(at: now, calendar: c).contains { r.key($0) == r.key(due) }
        guard completed || stillOpen else { return nil }
        return CalendarReminderEntry(reminder: r, due: due, date: r.displayDate(due, calendar: c))
    }
}
struct NotificationNavigationRequest: Equatable, Identifiable {
    let id = UUID()
    let destination: NotificationDestination
}

// Only delivered retries of the same occurrence are duplicates.
struct DeliveredNoticeStamp {
    let identifier: String
    let reminderID: UUID
    let occurrence: Date
    let deliveredAt: Date
}
enum NotificationGrouping {
    static let threadID = "nezabyla.all-reminders"
    static func taskThreadID(_ reminderID: UUID) -> String { "nezabyla.task." + reminderID.uuidString }
    static func olderDuplicates(_ notices: [DeliveredNoticeStamp]) -> [String] {
        let groups = Dictionary(grouping: notices) {
            $0.reminderID.uuidString + "|" + String($0.occurrence.timeIntervalSince1970)
        }
        return groups.values.flatMap { group in
            let ordered = group.sorted {
                if $0.deliveredAt == $1.deliveredAt { return $0.identifier > $1.identifier }
                return $0.deliveredAt > $1.deliveredAt
            }
            return ordered.dropFirst().map(\.identifier)
        }.sorted()
    }
}
struct PlannedNotice: Equatable {
    var reminderID: UUID; var occurrence: Date; var fire: Date; var index: Int
    var id: String { "\(reminderID.uuidString)|\(Int(occurrence.timeIntervalSince1970.rounded()))|\(Int(fire.timeIntervalSince1970.rounded()))" }
}
// Persist reservations instead of using the retry number: every new notification
// (including a future recurrence or a manual snooze) receives a fresh variant.
// Reconciliation retains reservations for unchanged identifiers, so opening the
// app, changing sound, or rebuilding the queue does not reshuffle their text.
struct PhraseRotation: Codable, Equatable {
    static let preferenceKey = "notifications.phraseRotation.v1"
    private(set) var cursors: [String: Int] = [:]
    private(set) var reservations: [String: Int] = [:]
    static func load(from defaults: UserDefaults = .standard) -> Self {
        guard let data = defaults.data(forKey: preferenceKey),
              let saved = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        return saved
    }
    func persist(to defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.preferenceKey) }
    }
    mutating func prepare(_ plan: [PlannedNotice], reminders: [Reminder], character: ReminderCharacter) -> [String: Int] {
        let byID = Dictionary(uniqueKeysWithValues: reminders.map { ($0.id, $0) })
        let living = Set(reminders.map { $0.id.uuidString })
        cursors = cursors.filter { living.contains(String($0.key.split(separator: "|").first ?? "")) }
        func stream(_ r: Reminder) -> String {
            r.id.uuidString + "|" + character.rawValue + "|" + (r.medication ? "med" : "task")
        }
        var keys: [(notice: PlannedNotice, stream: String, key: String)] = []
        for n in plan.sorted(by: { $0.fire == $1.fire ? $0.id < $1.id : $0.fire < $1.fire }) {
            guard let r = byID[n.reminderID], r.vary else { continue }
            let s = stream(r)
            keys.append((n, s, s + "|" + n.id))
        }
        let keep = Set(keys.map { $0.key })
        reservations = reservations.filter { keep.contains($0.key) && (0..<ReminderCharacter.variantCount).contains($0.value) }
        var occupied: [String: Set<Int>] = [:]
        for item in keys {
            if let value = reservations[item.key] { occupied[item.stream, default: []].insert(value) }
        }
        var result: [String: Int] = [:]
        for item in keys {
            if let value = reservations[item.key] {
                result[item.notice.id] = value
                continue
            }
            var value = max(0, cursors[item.stream] ?? 0) % ReminderCharacter.variantCount
            // The system queue has at most 60 entries; the bank has 400.
            // Avoid all variants still reserved for this stream, even on wrap.
            for _ in 0..<ReminderCharacter.variantCount {
                if !occupied[item.stream, default: []].contains(value) { break }
                value = (value + 1) % ReminderCharacter.variantCount
            }
            reservations[item.key] = value
            occupied[item.stream, default: []].insert(value)
            cursors[item.stream] = (value + 1) % ReminderCharacter.variantCount
            result[item.notice.id] = value
        }
        return result
    }
}
struct Planner {
    // Finite offline batch; allocate across tasks before spending slots on retries.
    static func plan(_ reminders: [Reminder], now: Date, calendar c: Calendar = .current, limit: Int = 60) -> [PlannedNotice] {
        let capacity = min(60, max(0, limit))
        guard capacity > 0 else { return [] }
        let future = c.date(byAdding: .day, value: 366, to: now) ?? now
        func earlier(_ a: PlannedNotice, _ b: PlannedNotice) -> Bool {
            a.fire == b.fire ? a.id < b.id : a.fire < b.fire
        }
        var queues: [[PlannedNotice]] = []
        var upcoming: [[PlannedNotice]] = []
        var priorityQueues: [[PlannedNotice]] = []
        var priorityStarts: [[PlannedNotice]] = []
        for r in reminders.filter({ $0.enabled && $0.sendsNotifications }).sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
            let from = r.rule == .once ? r.start : c.startOfDay(for: r.start)
            let dates = r.occurrenceCandidates(from: from, through: future, calendar: c)
            var chains: [[PlannedNotice]] = []
            var starts: [PlannedNotice] = []
            for (i, due) in dates.enumerated() {
                let key = r.key(due)
                if r.completed[key] != nil || r.isSkipped(due, calendar: c) { continue }
                let next = i + 1 < dates.count ? dates[i+1] : nil
                if r.medication, let next, next <= now { continue }
                guard let anchor = r.allowedSnooze(r.snoozed[key] ?? r.movedDate(due), calendar: c) else { continue }
                if !r.automaticRetry {
                    // One planned alert, or one explicit snooze; never restart
                    // a past alert on reopening the app.
                    if anchor > now && (!r.medication || next.map({ anchor < $0 }) ?? true) {
                        let notice = PlannedNotice(reminderID: r.id, occurrence: due, fire: anchor, index: r.snoozed[key] == nil ? 0 : 1)
                        chains.append([notice])
                        if anchor > now { starts.append(notice) }
                    }
                    continue
                }
                let elapsed = max(0, now.timeIntervalSince(anchor))
                let retrySeconds = Double(r.retryMinutes) * 60
                let first = anchor > now ? 0 : Int(floor(elapsed / retrySeconds)) + 1
                var chain: [PlannedNotice] = []
                for n in first..<(first + 24) {
                    let fire = anchor.addingTimeInterval(Double(n) * retrySeconds)
                    if r.medication, let next, fire >= next { break }
                    guard fire > now, !r.isSuspended(on: fire, calendar: c) else { continue }
                    chain.append(PlannedNotice(reminderID: r.id, occurrence: due, fire: fire, index: n + (r.snoozed[key] == nil ? 0 : 1)))
                }
                if let firstNotice = chain.first {
                    chains.append(chain)
                    if anchor > now && firstNotice.fire == anchor { starts.append(firstNotice) }
                }
            }
            // Interleave occurrence chains with the same fire time, and prefer
            // the earliest deadline for the first slot of each task.
            let candidates = chains.flatMap { $0 }.sorted(by: earlier)
            if !candidates.isEmpty {
                queues.append(candidates)
                let futureStarts = Array(starts.sorted(by: earlier).prefix(3))
                upcoming.append(futureStarts)
                if r.priority && r.automaticRetry {
                    // Reserve the earliest unfinished occurrence, not retries
                    // from distant future dates. Keep its following dates too.
                    if let first = candidates.first {
                        priorityQueues.append(Array(candidates.filter { $0.occurrence == first.occurrence }.prefix(24)))
                        priorityStarts.append(futureStarts)
                    }
                }
            }
        }
        var chosen: [PlannedNotice] = []
        var seen = Set<String>()
        func add(_ n: PlannedNotice) {
            guard chosen.count < capacity, seen.insert(n.id).inserted else { return }
            chosen.append(n)
        }
        // First cover today's tasks; don't let distant future alerts displace
        // an active priority retry when the queue is crowded.
        let firstAlerts = queues.compactMap({ $0.first }).sorted(by: earlier)
        let cutoff = now.addingTimeInterval(24 * 3600)
        for n in firstAlerts where n.fire <= cutoff { add(n) }
        for n in priorityQueues.compactMap({ $0.first }).sorted(by: earlier) { add(n) }
        // First protect the next scheduled date of important tasks, then
        // reserve near-term retries in fair rounds before distant ordinary dates.
        // Leave at least a quarter of remaining capacity for other tasks.
        for n in priorityStarts.compactMap({ $0.first }).sorted(by: earlier) { add(n) }
        let priorityBudget = chosen.count + max(0, (capacity - chosen.count) * 3 / 4)
        for rank in 0..<24 {
            for n in priorityQueues.compactMap({ $0.count > rank ? $0[rank] : nil }).sorted(by: earlier) {
                if chosen.count < priorityBudget { add(n) }
            }
        }
        // Allocate first alerts for the remaining future tasks before reserving
        // additional future dates.
        for n in firstAlerts { add(n) }
        // Protect up to three upcoming regular dates per task, in rounds.
        // On overload, earlier dates win within each round.
        for rank in 0..<3 {
            for n in upcoming.compactMap({ $0.count > rank ? $0[rank] : nil }).sorted(by: earlier) { add(n) }
        }
        // Share remaining retry slots across tasks, instead of letting one
        // overdue task exhaust the queue. Skip already reserved identifiers.
        var positions = Array(repeating: 0, count: queues.count)
        while chosen.count < capacity {
            var round: [PlannedNotice] = []
            for i in queues.indices {
                while positions[i] < queues[i].count && seen.contains(queues[i][positions[i]].id) { positions[i] += 1 }
                if positions[i] < queues[i].count {
                    round.append(queues[i][positions[i]])
                    positions[i] += 1
                }
            }
            if round.isEmpty { break }
            for n in round.sorted(by: earlier) { add(n) }
        }
        return chosen.sorted(by: earlier)
    }
}

enum NoticeTone: String, CaseIterable, Identifiable {
    case silent, system, air, calm, phone, lockscreen, reminder, message
    static let preferenceKey = "notifications.tone"
    var id: String { rawValue }
    var name: String {
        switch self {
        case .silent: return "Без звука"
        case .system: return "Системный"
        case .air: return "Воздух"
        case .calm: return "Спокойный"
        case .phone: return "Телефонный"
        case .lockscreen: return "Экран блокировки"
        case .reminder: return "Двухнотное напоминание"
        case .message: return "Входящее сообщение"
        }
    }
    var filename: String? { self == .silent || self == .system ? nil : rawValue + ".wav" }
    static var selected: NoticeTone { load(from: .standard) }
    static func load(from defaults: UserDefaults) -> NoticeTone {
        let saved = defaults.string(forKey: preferenceKey) ?? ""
        if let choice = NoticeTone(rawValue: saved) { return choice }
        // Old custom sounds were explicitly rejected. Do not select a new sound without the user's action.
        if ["drop", "bell", "morning", "spark", "breeze", "pearl", "wood", "piano", "sun", "cloud", "chime", "wink"].contains(saved) {
            NoticeTone.silent.persist(to: defaults)
        }
        return .silent
    }
    func persist(to defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.preferenceKey)
    }
}

enum ReminderSection: String, CaseIterable, Identifiable {
    case today, upcoming, overdue, completed, all
    var id: String { rawValue }
    var title: String {
        switch self {
        case .today: return "Сегодня"
        case .upcoming: return "Предстоящие"
        case .overdue: return "Просроченные"
        case .completed: return "Выполненные"
        case .all: return "Все напоминания"
        }
    }
    var symbol: String {
        switch self {
        case .today: return "calendar"
        case .upcoming: return "calendar.badge.clock"
        case .overdue: return "clock.badge.exclamationmark"
        case .completed: return "checkmark.circle"
        case .all: return "tray.full"
        }
    }
    func matches(_ r: Reminder, now: Date, calendar c: Calendar = .current) -> Bool {
        let start = c.startOfDay(for: now)
        let tomorrow = c.date(byAdding: .day, value: 1, to: start) ?? start
        if r.archived && self != .completed { return false }
        switch self {
        case .all:
            // Completed one-off reminders deleted from history are no longer shown.
            if r.rule == .once && r.completed[r.key(r.start)] != nil && r.visibleCompletions.isEmpty { return false }
            return true
        case .completed: return !r.visibleCompletions.isEmpty
        case .today:
            return r.displayedOccurrences(from: start, through: tomorrow.addingTimeInterval(-1), calendar: c).contains { !(r.hiddenCompletionKeys ?? []).contains(r.key($0)) } ||
                r.visibleCompletions.values.contains { c.isDate($0, inSameDayAs: now) }
        case .overdue: return r.openOccurrences(at: now, calendar: c).contains { r.displayDate($0, calendar: c) < start }
        case .upcoming:
            let end = c.date(byAdding: .day, value: 366, to: now) ?? now
            return r.displayedOccurrences(from: tomorrow, through: end, calendar: c).contains { r.completed[r.key($0)] == nil }
        }
    }
}


// Calendar entries retain original occurrence identity, with separate effective dates.
struct CalendarReminderEntry: Identifiable {
    let reminder: Reminder
    let due: Date
    let date: Date
    var id: String { reminder.id.uuidString + "|" + reminder.key(due) }
    var completed: Bool { reminder.completed[reminder.key(due)] != nil }
}
enum ReminderCalendar {
    static func shiftDay(_ day: Date, by amount: Int, calendar c: Calendar = .current) -> Date? {
        c.date(byAdding: .day, value: amount, to: c.startOfDay(for: day)).map { c.startOfDay(for: $0) }
    }
    static func dayEntries(_ reminders: [Reminder], day: Date, calendar c: Calendar = .current) -> [CalendarReminderEntry] {
        let start = c.startOfDay(for: day)
        guard let end = shiftDay(start, by: 1, calendar: c) else { return [] }
        return entries(reminders, from: start, through: end.addingTimeInterval(-1), calendar: c)
    }
    static func entries(_ reminders: [Reminder], from: Date, through: Date, calendar c: Calendar = .current) -> [CalendarReminderEntry] {
        reminders.flatMap { r -> [CalendarReminderEntry] in
            var dates = r.displayedOccurrences(from: from, through: through, calendar: c)
            let keys = Set(dates.map { r.key($0) })
            for k in r.visibleCompletions.keys where !keys.contains(k) {
                guard let seconds = Double(k) else { continue }
                let due = Date(timeIntervalSince1970: seconds)
                let display = r.displayDate(due, calendar: c)
                if display >= from && display <= through { dates.append(due) }
            }
            return dates.filter { !(r.hiddenCompletionKeys ?? []).contains(r.key($0)) }
                .map { CalendarReminderEntry(reminder: r, due: $0, date: r.displayDate($0, calendar: c)) }
        }.sorted { $0.date == $1.date ? $0.id < $1.id : $0.date < $1.date }
    }
}





// Bulk history cleanup is intentionally personal-only. Retain all completion
// identities for active recurring tasks and medication safety. Remove finished
// ordinary one-off cards and archived records, neither of which has future work.
enum CompletedHistoryCleanup {
    static func clearPersonal(_ reminders: [Reminder]) -> [Reminder] {
        reminders.compactMap { original in
            guard !original.isWork, !original.visibleCompletions.isEmpty else { return original }
            var r = original
            let keys = Array(r.visibleCompletions.keys)
            for key in keys { _ = r.hideCompletion(key) }
            if r.archived && !r.medication { return nil }
            if !r.medication && r.rule == .once && r.completed[r.key(r.start)] != nil { return nil }
            return r
        }
    }
}

// Work and personal tasks share persistent occurrence identities, completion
// and history. Only personal reminders enter the individual notification queue.
enum WorkPlanner {
    static func personal(_ reminders: [Reminder]) -> [Reminder] { reminders.filter { !$0.isWork } }
    static func work(_ reminders: [Reminder]) -> [Reminder] { reminders.filter { $0.isWork } }
    static func overdue(_ reminders: [Reminder], now: Date, calendar c: Calendar = .current) -> [CalendarReminderEntry] {
        let today = c.startOfDay(for: now)
        return work(reminders).flatMap { r in
            r.openOccurrences(at: now, calendar: c).compactMap { due -> CalendarReminderEntry? in
                let date = r.displayDate(due, calendar: c)
                return date < today ? CalendarReminderEntry(reminder: r, due: due, date: date) : nil
            }
        }.sorted { $0.date == $1.date ? $0.id < $1.id : $0.date < $1.date }
    }
    static func monthEntries(_ reminders: [Reminder], day: Date, calendar c: Calendar = .current) -> [CalendarReminderEntry] {
        guard let month = c.dateInterval(of: .month, for: day) else { return [] }
        return ReminderCalendar.entries(work(reminders), from: month.start, through: month.end.addingTimeInterval(-1), calendar: c)
    }
    static func period(_ day: Date, calendar c: Calendar = .current) -> Int {
        let number = c.component(.day, from: day)
        return number <= 10 ? 0 : number <= 20 ? 1 : 2
    }
}
