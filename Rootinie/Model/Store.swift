import Foundation
import Observation

/// Guarda os dias num JSON em ~/Library/Application Support/Rootinie/entries.json.
/// Simples de inspecionar e fácil de sincronizar depois.
@Observable
final class Store {
    private(set) var entries: [String: DayEntry] = [:]
    @ObservationIgnored private let url: URL

    init(url: URL? = nil) {
        self.url = url ?? Store.defaultURL()
        load()
    }

    static func defaultURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Rootinie", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("entries.json")
    }

    func entry(_ day: String) -> DayEntry {
        entries[day] ?? DayEntry(day: day)
    }

    func update(_ day: String, _ change: (inout DayEntry) -> Void) {
        var e = entry(day)
        change(&e)
        guard e != entries[day] else { return }
        entries[day] = e
        save()
    }

    func streak(today: String, skipWeekends: Bool) -> Int {
        Streak.count(entries: entries, today: today, skipWeekends: skipWeekends)
    }

    private func load() {
        guard let data = try? Data(contentsOf: url) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let list = try? decoder.decode([DayEntry].self, from: data) else { return }
        entries = Dictionary(list.map { ($0.day, $0) }, uniquingKeysWith: { _, last in last })
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let list = entries.values.sorted { $0.day < $1.day }
        guard let data = try? encoder.encode(list) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
