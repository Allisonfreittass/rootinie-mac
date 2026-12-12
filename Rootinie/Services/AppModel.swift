#if os(macOS)
import AppKit
import CoreGraphics
#endif
import Foundation
import Observation
import SwiftUI

/// Cérebro do app: relógio, rotina (bom dia / fim do dia), modo foco, lembretes e tempo de tela.
@Observable
final class AppModel {
    let prefs = Preferences()
    let store = Store()
    @ObservationIgnored let notifier = Notifier()
    #if os(macOS)
    @ObservationIgnored let windows = WindowPresenter()
    #else
    let windows = WindowPresenter()
    #endif

    private(set) var now = Date()
    private(set) var focusUntil: Date?
    private(set) var focusStartedAt: Date?
    private(set) var nextDue: [BreakKind: Date] = [:]
    /// Desde quando a pessoa está usando o Mac sem pausa.
    private(set) var activeSince = Date()

    @ObservationIgnored private var ticks = 0
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private let defaults = UserDefaults.standard

    private static let tickSeconds = 30
    private static let idleResetSeconds: Double = 60
    private static let awaySeconds: Double = 5 * 60

    init() {
        focusUntil = defaults.object(forKey: "focusUntil") as? Date
        focusStartedAt = defaults.object(forKey: "focusStartedAt") as? Date
        windows.model = self
        notifier.onAction = { [weak self] action, kind in
            self?.handleNotification(action: action, kind: kind)
        }
        notifier.onOpen = { [weak self] window in
            self?.windows.show(window)
        }
        #if os(iOS)
        // No iPhone o "uso contínuo" começa no início do expediente.
        let start = DayKey.at(minutes: prefs.morningMinutes, on: now)
        if start < now, !isOffDay { activeSince = start }
        #endif
        notifier.setUp()

        loop = Task { [weak self] in
            #if DEBUG && os(macOS)
            // Ex.: open Rootinie.app --args -preview morning  (morning | endOfDay | today | water | eyes | breathe)
            if let preview = UserDefaults.standard.string(forKey: "preview") {
                self?.openPreview(preview)
            }
            #endif
            _ = await self?.notifier.requestAuthorization()
            self?.rescheduleReminders()
            try? await Task.sleep(for: .seconds(2))
            self?.evaluateRoutine()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self else { return }
                self.everySecond()
            }
        }
    }

    // MARK: - Leitura

    var todayKey: String { DayKey.key(now) }
    var today: DayEntry { store.entry(todayKey) }

    var greeting: String {
        let hour = DayKey.calendar.component(.hour, from: now)
        let base = hour < 12 ? "Bom dia" : (hour < 18 ? "Boa tarde" : "Boa noite")
        return prefs.name.trimmed.isEmpty ? base : "\(base), \(prefs.name.trimmed)"
    }

    var streak: Int { store.streak(today: todayKey, skipWeekends: prefs.skipWeekends) }

    var yesterday: DayEntry? {
        guard let d = DayKey.date(todayKey) else { return nil }
        return store.entries[DayKey.key(DayKey.previous(d, skipWeekends: prefs.skipWeekends))]
    }

    var isFirstDay: Bool { store.entries.values.allSatisfy { !$0.hasContent } }

    var isFocusing: Bool { focusRemaining != nil }

    var focusRemaining: TimeInterval? {
        guard let until = focusUntil, until > now else { return nil }
        return until.timeIntervalSince(now)
    }

    var focusProgress: Double {
        guard let until = focusUntil, let start = focusStartedAt else { return 0 }
        let total = until.timeIntervalSince(start)
        guard total > 0 else { return 0 }
        return min(1, max(0, now.timeIntervalSince(start) / total))
    }

    var activeMinutes: Int { max(0, Int(now.timeIntervalSince(activeSince) / 60)) }

    var nextReminder: (kind: BreakKind, date: Date)? {
        nextDue
            .filter { prefs.isEnabled($0.key) }
            .min { $0.value < $1.value }
            .map { (kind: $0.key, date: $0.value) }
    }

    var lastWeek: [DaySlot] {
        (0..<7).reversed().compactMap { offset in
            guard let d = DayKey.calendar.date(byAdding: .day, value: -offset, to: now) else { return nil }
            let k = DayKey.key(d)
            return DaySlot(key: k, date: d, entry: store.entries[k], isToday: offset == 0)
        }
    }

    func breaksDone(_ kind: BreakKind? = nil) -> Int {
        today.breaks.filter { $0.action == .done && (kind == nil || $0.kind == kind) }.count
    }

    func minutesSinceLast(_ kind: BreakKind) -> Int {
        let last = today.breaks.last { $0.kind == kind && $0.action == .done }?.at
        let since = max(last ?? activeSince, activeSince)
        return max(0, Int(now.timeIntervalSince(since) / 60))
    }

    // MARK: - Ações

    func setFocusTask(_ task: String) {
        let t = task.trimmed
        store.update(todayKey) {
            if $0.focusTask != (t.isEmpty ? nil : t) { $0.focusCompleted = nil }
            $0.focusTask = t.isEmpty ? nil : t
        }
    }

    func startFocus() {
        focusStartedAt = now
        focusUntil = now.addingTimeInterval(TimeInterval(prefs.focusMinutes * 60))
        persistFocus()
        planNotifications()
    }

    func endFocus(finished: Bool) {
        focusUntil = nil
        focusStartedAt = nil
        persistFocus()
        nextDue = [:]
        planNotifications()
        if finished { windows.show(.breakSession(.breathe)) }
    }

    func logBreak(_ kind: BreakKind, _ action: BreakAction) {
        store.update(todayKey) {
            $0.breaks.append(BreakRecord(kind: kind, action: action, at: .now))
            if kind == .water && action == .done { $0.waterGlasses += 1 }
        }
        if action == .done {
            activeSince = now
            nextDue[kind] = now.addingTimeInterval(interval(kind))
            planNotifications()
        }
    }

    func snooze(_ kind: BreakKind, minutes: Int = 15) {
        logBreak(kind, .snoozed)
        nextDue[kind] = now.addingTimeInterval(TimeInterval(minutes * 60))
        planNotifications()
    }

    func adjustWater(_ delta: Int) {
        store.update(todayKey) { $0.waterGlasses = max(0, $0.waterGlasses + delta) }
    }

    func saveEndOfDay(mood: Mood?, journal: String, note: String, focusCompleted: Bool?) {
        store.update(todayKey) {
            $0.mood = mood
            $0.journal = journal.trimmed
            $0.tomorrowNote = note.trimmed
            if focusCompleted != nil { $0.focusCompleted = focusCompleted }
        }
    }

    func rescheduleReminders() {
        nextDue = [:]
        planNotifications()
    }

    /// Chamado quando o app volta para a frente (no iPhone).
    func becameActive() {
        now = Date()
        planNotifications()
        evaluateRoutine()
    }

    /// No iPhone o app não roda em segundo plano: os avisos dos próximos dias são agendados
    /// de uma vez e refeitos sempre que algo muda. No Mac os lembretes saem na hora, pelo relógio.
    func planNotifications() {
        #if os(iOS)
        var plan: [Notifier.Planned] = []
        var due: [BreakKind: Date] = [:]
        let cal = DayKey.calendar
        let morningShown = defaults.string(forKey: "morningShown")
        for offset in 0..<3 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            if prefs.skipWeekends && DayKey.isWeekend(day) { continue }
            let start = DayKey.at(minutes: prefs.morningMinutes, on: day)
            let end = DayKey.at(minutes: prefs.endOfDayMinutes, on: day)
            let key = DayKey.key(day)
            if start > now, morningShown != key { plan.append(.init(kind: .morning, date: start)) }
            if end > now, store.entries[key]?.mood == nil { plan.append(.init(kind: .endOfDay, date: end)) }

            for kind in BreakKind.allCases where prefs.isEnabled(kind) {
                let step = interval(kind)
                var t: Date
                if offset == 0, let next = nextDue[kind] {
                    t = next
                } else {
                    t = max(start, offset == 0 ? now : start).addingTimeInterval(step)
                }
                while t < end {
                    let blocked = focusUntil.map { t < $0 } ?? false
                    if t > now, !blocked {
                        plan.append(.init(kind: .breakTime(kind), date: t))
                        if due[kind] == nil { due[kind] = t }
                    }
                    t = t.addingTimeInterval(step)
                }
            }
        }
        if let until = focusUntil, until > now { plan.append(.init(kind: .focusDone, date: until)) }
        nextDue = due
        let sound = prefs.sound
        Task { await notifier.replacePlanned(plan, sound: sound) }
        #endif
    }

    // MARK: - Relógio

    private func everySecond() {
        now = Date()
        if let until = focusUntil, until <= now { endFocus(finished: true) }
        ticks += 1
        if ticks % Self.tickSeconds == 0 { tick() }
    }

    private func tick() {
        #if os(iOS)
        evaluateRoutine()
        return
        #else
        let idle = Self.idleSeconds()
        if idle < Self.idleResetSeconds {
            store.update(todayKey) { $0.screenTimeSec += Self.tickSeconds }
        } else {
            activeSince = now
        }
        evaluateRoutine()
        evaluateReminders(idle: idle)
        #endif
    }

    private var isOffDay: Bool { prefs.skipWeekends && DayKey.isWeekend(now) }

    /// Abre o bom dia e o fim do dia uma vez por dia, no horário escolhido.
    func evaluateRoutine() {
        guard !isOffDay else { return }
        let morning = DayKey.at(minutes: prefs.morningMinutes, on: now)
        let evening = DayKey.at(minutes: prefs.endOfDayMinutes, on: now)

        if now >= morning, now < evening, defaults.string(forKey: "morningShown") != todayKey {
            defaults.set(todayKey, forKey: "morningShown")
            windows.show(.morning)
        }
        if now >= evening, defaults.string(forKey: "endOfDayShown") != todayKey, today.mood == nil {
            defaults.set(todayKey, forKey: "endOfDayShown")
            windows.show(.endOfDay)
        }
    }

    /// Cada tipo de pausa tem o próprio intervalo, e só dentro do horário de trabalho.
    private func evaluateReminders(idle: Double) {
        let start = DayKey.at(minutes: prefs.morningMinutes, on: now)
        let end = DayKey.at(minutes: prefs.endOfDayMinutes, on: now)
        guard now >= start, now < end, !isOffDay else {
            nextDue = [:]
            return
        }
        if isFocusing { return }
        if prefs.pauseWhenAway && idle >= Self.awaySeconds { return }

        for kind in BreakKind.allCases where prefs.isEnabled(kind) {
            guard let due = nextDue[kind] else {
                nextDue[kind] = now.addingTimeInterval(interval(kind))
                continue
            }
            guard now >= due else { continue }

            notifier.post(kind, activeMinutes: activeMinutes, sound: prefs.sound)
            nextDue[kind] = now.addingTimeInterval(interval(kind))
            // Nunca duas pausas em menos de 5 minutos.
            let floor = now.addingTimeInterval(5 * 60)
            for other in BreakKind.allCases where other != kind {
                if let d = nextDue[other], d < floor { nextDue[other] = floor }
            }
            return
        }
    }

    private func handleNotification(action: String, kind: BreakKind) {
        switch action {
        case Notifier.Action.done: logBreak(kind, .done)
        case Notifier.Action.snooze: snooze(kind)
        default: windows.show(.breakSession(kind))
        }
    }

    private func interval(_ kind: BreakKind) -> TimeInterval {
        TimeInterval(prefs.interval(kind) * 60)
    }

    #if DEBUG && os(macOS)
    private func openPreview(_ name: String) {
        switch name {
        case "snapshot": snapshotAll()
        case "morning": windows.show(.morning)
        case "endOfDay": windows.show(.endOfDay)
        case "today": windows.show(.todayPreview)
        default: if let kind = BreakKind(rawValue: name) { windows.show(.breakSession(kind)) }
        }
    }

    /// Salva PNGs de cada tela em ROOTINIE_SNAPSHOTS (ou /tmp) e fecha o app.
    private func snapshotAll() {
        let env = ProcessInfo.processInfo.environment
        let dir = URL(fileURLWithPath: env["ROOTINIE_SNAPSHOTS"] ?? NSTemporaryDirectory())
        if env["ROOTINIE_DARK"] != nil { NSApp.appearance = NSAppearance(named: .darkAqua) }
        let screens: [(String, AnyView)] = [
            ("today", AnyView(TodayPanel())),
            ("morning", AnyView(MorningView())),
            ("endOfDay", AnyView(EndOfDayView())),
            ("water", AnyView(BreakSessionView(kind: .water))),
            ("eyes", AnyView(BreakSessionView(kind: .eyes))),
            ("breathe", AnyView(BreakSessionView(kind: .breathe))),
        ]
        for (name, view) in screens {
            let renderer = ImageRenderer(content: view.environment(self))
            renderer.scale = 2
            guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
                  let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { continue }
            try? png.write(to: dir.appendingPathComponent("\(name).png"))
        }
        NSApp.terminate(nil)
    }
    #endif

    private func persistFocus() {
        defaults.set(focusUntil, forKey: "focusUntil")
        defaults.set(focusStartedAt, forKey: "focusStartedAt")
    }

    #if os(macOS)
    /// Segundos desde o último uso de teclado, mouse ou trackpad.
    private static func idleSeconds() -> Double {
        guard let any = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
    }
    #endif
}
