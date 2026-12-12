import Foundation

/// Datas sempre no fuso local. A versão Electron usava UTC (toISOString), então
/// no Brasil tudo salvo depois das 21h caía no dia seguinte.
enum DayKey {
    static var calendar: Calendar { Calendar.current }

    static func key(_ date: Date = .now) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(_ key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }

    static func isWeekend(_ date: Date) -> Bool {
        calendar.isDateInWeekend(date)
    }

    static func previous(_ date: Date, skipWeekends: Bool) -> Date {
        var d = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        while skipWeekends && isWeekend(d) {
            d = calendar.date(byAdding: .day, value: -1, to: d) ?? d
        }
        return d
    }

    /// Horário do dia em minutos desde a meia-noite (ex.: 9h = 540).
    static func at(minutes: Int, on date: Date = .now) -> Date {
        calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date) ?? date
    }

    static func minutes(of date: Date) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}

enum Streak {
    /// Dias seguidos com humor registrado. Hoje ainda sem registro não quebra a sequência:
    /// conta a partir do último dia útil.
    static func count(entries: [String: DayEntry], today: String, skipWeekends: Bool) -> Int {
        guard var cursor = DayKey.date(today) else { return 0 }
        if entries[today]?.mood == nil {
            cursor = DayKey.previous(cursor, skipWeekends: skipWeekends)
        }
        var n = 0
        while entries[DayKey.key(cursor)]?.mood != nil {
            n += 1
            cursor = DayKey.previous(cursor, skipWeekends: skipWeekends)
        }
        return n
    }
}

enum Fmt {
    private static let longDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "EEEE, d 'de' MMMM"
        return f
    }()

    private static let weekdays = ["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"]

    /// "Sexta, 11 de dezembro"
    static func longDate(_ date: Date) -> String {
        let text = longDateFormatter.string(from: date).replacingOccurrences(of: "-feira", with: "")
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    static func weekday(_ date: Date) -> String {
        weekdays[DayKey.calendar.component(.weekday, from: date) - 1]
    }

    /// "4 h 12 min" ou "35 min"
    static func duration(_ seconds: Int) -> String {
        minutes(seconds / 60)
    }

    /// "52 min", "2 h" ou "1 h 30 min"
    static func minutes(_ m: Int) -> String {
        guard m >= 60 else { return "\(m) min" }
        return m % 60 == 0 ? "\(m / 60) h" : "\(m / 60) h \(m % 60) min"
    }

    /// Versão curta pros números grandes dos cartões: "52m", "1h30".
    static func compact(_ m: Int) -> String {
        m >= 60 ? "\(m / 60)h\(String(format: "%02d", m % 60))" : "\(m)m"
    }

    /// "42:10"
    static func clock(_ interval: TimeInterval) -> String {
        let s = max(0, Int(interval.rounded(.up)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    static func hhmm(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}
