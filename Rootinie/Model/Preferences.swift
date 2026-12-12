import Foundation
import Observation

/// Ajustes do usuário, salvos no UserDefaults.
@Observable
final class Preferences {
    @ObservationIgnored private let defaults: UserDefaults

    var name: String { didSet { defaults.set(name, forKey: Key.name) } }
    var morningMinutes: Int { didSet { defaults.set(morningMinutes, forKey: Key.morning) } }
    var endOfDayMinutes: Int { didSet { defaults.set(endOfDayMinutes, forKey: Key.endOfDay) } }
    var skipWeekends: Bool { didSet { defaults.set(skipWeekends, forKey: Key.skipWeekends) } }
    var sound: Bool { didSet { defaults.set(sound, forKey: Key.sound) } }
    var focusMinutes: Int { didSet { defaults.set(focusMinutes, forKey: Key.focus) } }
    var pauseWhenAway: Bool { didSet { defaults.set(pauseWhenAway, forKey: Key.pauseWhenAway) } }
    var waterGoal: Int { didSet { defaults.set(waterGoal, forKey: Key.waterGoal) } }
    private(set) var enabled: [BreakKind: Bool]
    private(set) var intervals: [BreakKind: Int]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.morning: 9 * 60,
            Key.endOfDay: 18 * 60,
            Key.skipWeekends: true,
            Key.sound: true,
            Key.focus: 90,
            Key.pauseWhenAway: true,
            Key.waterGoal: 8,
            Key.enabled(.water): true, Key.enabled(.eyes): true, Key.enabled(.breathe): true,
            Key.interval(.water): 90, Key.interval(.eyes): 40, Key.interval(.breathe): 120,
        ])
        name = defaults.string(forKey: Key.name) ?? ""
        morningMinutes = defaults.integer(forKey: Key.morning)
        endOfDayMinutes = defaults.integer(forKey: Key.endOfDay)
        skipWeekends = defaults.bool(forKey: Key.skipWeekends)
        sound = defaults.bool(forKey: Key.sound)
        focusMinutes = defaults.integer(forKey: Key.focus)
        pauseWhenAway = defaults.bool(forKey: Key.pauseWhenAway)
        waterGoal = defaults.integer(forKey: Key.waterGoal)
        enabled = Dictionary(uniqueKeysWithValues: BreakKind.allCases.map { ($0, defaults.bool(forKey: Key.enabled($0))) })
        intervals = Dictionary(uniqueKeysWithValues: BreakKind.allCases.map { ($0, defaults.integer(forKey: Key.interval($0))) })
    }

    func isEnabled(_ kind: BreakKind) -> Bool { enabled[kind] ?? true }
    func interval(_ kind: BreakKind) -> Int { max(5, intervals[kind] ?? 60) }

    func setEnabled(_ kind: BreakKind, _ value: Bool) {
        enabled[kind] = value
        defaults.set(value, forKey: Key.enabled(kind))
    }

    func setInterval(_ kind: BreakKind, _ minutes: Int) {
        intervals[kind] = minutes
        defaults.set(minutes, forKey: Key.interval(kind))
    }

    private enum Key {
        static let name = "name"
        static let morning = "morningMinutes"
        static let endOfDay = "endOfDayMinutes"
        static let skipWeekends = "skipWeekends"
        static let sound = "sound"
        static let focus = "focusMinutes"
        static let pauseWhenAway = "pauseWhenAway"
        static let waterGoal = "waterGoal"
        static func enabled(_ k: BreakKind) -> String { "reminder.\(k.rawValue).enabled" }
        static func interval(_ k: BreakKind) -> String { "reminder.\(k.rawValue).interval" }
    }
}
