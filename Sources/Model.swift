import Foundation

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case once, daily, weekdays, selected, monthly, days, weeks
    var id: String { rawValue }
    var label: String { switch self {
    case .once: return "Без повтора"
    case .daily: return "Каждый день"
    case .weekdays: return "По будням"
    case .selected: return "По дням недели"
    case .monthly: return "Раз в месяц"
    case .days: return "Через несколько дней"
    case .weeks: return "Через несколько недель"
    } }
}
struct ClockTime: Codable, Equatable {
    var hour: Int; var minute: Int
    init(_ date: Date, calendar: Calendar = .current) { hour = calendar.component(.hour, from: date); minute = calendar.component(.minute, from: date) }
    var label: String { String(format: "%02d:%02d", hour, minute) }
    func date(calendar: Calendar = .current) -> Date { calendar.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date() }
}
struct Reminder: Codable, Identifiable {
    var id = UUID()
    var title = ""
    var start = Date().addingTimeInterval(3600)
    var rule: RepeatRule = .once
    var interval = 2
    var weekdays = [2,3,4,5,6]
    var customTimes: [Int:ClockTime] = [:]
    var medication = false
    var vary = false
    var enabled = true
    var completed: [String:Date] = [:]
    var snoozed: [String:Date] = [:]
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
        switch rule { case .once: return start.formatted(date: .abbreviated, time: .shortened); case .monthly: return "Ежемесячно, \(Calendar.current.component(.day, from: start))-го в \(t)"; case .days: return "Интервал: \(interval) дн. в \(t)"; case .weeks: return "Интервал: \(interval) нед. в \(t)"; default: return "\(rule.label) в \(t)" }
    }
    func key(_ date: Date) -> String { String(Int(date.timeIntervalSince1970.rounded())) }
    func occurrences(from: Date, through: Date, calendar c: Calendar = .current) -> [Date] {
        guard enabled, through >= from else { return [] }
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
            case .monthly: match = c.component(.day, from: d) == c.component(.day, from: start)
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
    func body(at index: Int) -> String {
        if medication {
            if !vary { return index == 0 ? title : "\(title). Уже приняла?" }
            let phrases = ["\(title). У меня к тебе таблеточный вопрос: уже приняла?", "\(title). Маленькая проверка: таблетка принята?", "\(title). Таблетка ждёт галочку. Уже приняла?"]
            return phrases[index % phrases.count]
        }
        if !vary { return title }
        let phrases = ["\(title). Уже готово?", "\(title). Мне для протокола нужна галочка. Сделано?", "\(title). Ненавязчиво напоминаю. Получилось?"]
        return phrases[index % phrases.count]
    }
}
struct PlannedNotice: Equatable {
    var reminderID: UUID; var occurrence: Date; var fire: Date; var index: Int
    var id: String { "\(reminderID.uuidString)|\(Int(occurrence.timeIntervalSince1970.rounded()))|\(Int(fire.timeIntervalSince1970.rounded()))" }
}
struct Planner {
    // Finite offline batch. Reserve one upcoming occurrence per task first, then fill by time.
    static func plan(_ reminders: [Reminder], now: Date, calendar c: Calendar = .current, limit: Int = 60) -> [PlannedNotice] {
        let past = c.date(byAdding: .day, value: -366, to: now) ?? now
        let future = c.date(byAdding: .day, value: 366, to: now) ?? now
        var all: [PlannedNotice] = []; var reserved: [PlannedNotice] = []
        for r in reminders where r.enabled {
            let from = r.rule == .once ? r.start : min(r.start.addingTimeInterval(-86400), past)
            let dates = r.occurrences(from: from, through: future, calendar: c)
            var candidates: [PlannedNotice] = []
            for (i,due) in dates.enumerated() {
                let k = r.key(due)
                if r.completed[k] != nil { continue }
                let next = i+1 < dates.count ? dates[i+1] : nil
                if r.medication, let next, next <= now { continue }
                let anchor = r.snoozed[k] ?? due
                let elapsed = max(0, now.timeIntervalSince(anchor))
                let first = anchor > now ? 0 : Int(floor(elapsed / 600)) + 1
                // Allocate bounded chains, then globally limit pending requests.
                for n in first..<(first+24) {
                    let fire = anchor.addingTimeInterval(Double(n)*600)
                    if r.medication, let next, fire >= next { break }
                    if fire > now { candidates.append(PlannedNotice(reminderID: r.id, occurrence: due, fire: fire, index: n + (r.snoozed[k] == nil ? 0 : 1))) }
                }
            }
            candidates.sort { $0.fire < $1.fire }
            if let first = candidates.first { reserved.append(first) }
            if let firstFuture = candidates.first(where: { $0.occurrence > now && $0.fire == $0.occurrence }), !reserved.contains(firstFuture) { reserved.append(firstFuture) }
            all.append(contentsOf: candidates)
        }
        reserved.sort { $0.fire < $1.fire }; all.sort { $0.fire < $1.fire }
        var chosen: [PlannedNotice] = []; var seen = Set<String>()
        for n in reserved + all where chosen.count < limit { if seen.insert(n.id).inserted { chosen.append(n) } }
        return chosen.sorted { $0.fire < $1.fire }
    }
}
