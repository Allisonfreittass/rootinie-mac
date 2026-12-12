import SwiftUI

/// Pausa guiada: respiro (4-4-6), olhos (20s) ou água (contador de copos).
struct BreakSessionView: View {
    let kind: BreakKind
    @Environment(AppModel.self) private var model
    @State private var finished = false
    @State private var finishing = false

    var body: some View {
        VStack(spacing: 20) {
            if finished {
                done
            } else {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: kind.symbol).font(.system(size: 11, weight: .bold))
                        Text(kind.title).font(.rCaption)
                    }
                    .foregroundStyle(kind.tone.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .paper(kind.tone.soft, radius: 99)
                    Spacer()
                    Text(model.breaksDone(kind) == 0 ? "Primeira de hoje" : "\(model.breaksDone(kind) + 1)ª de hoje")
                        .font(.rCallout).foregroundStyle(Palette.textSecondary)
                }
                switch kind {
                case .breathe: BreatheExercise(onFinish: finish)
                case .eyes: EyesExercise(onFinish: finish)
                case .water: WaterExercise(onFinish: finish)
                }
                HStack(spacing: 8) {
                    Button("Pular") {
                        model.logBreak(kind, .skipped)
                        close()
                    }
                    .buttonStyle(.r(.plain, fullWidth: true))
                    Button("Daqui a 15 min") {
                        model.snooze(kind)
                        close()
                    }
                    .buttonStyle(.r(.secondary, fullWidth: true))
                }
            }
        }
        .windowChrome(width: 400)
        .animation(Motion.page, value: finished)
    }

    private var done: some View {
        VStack(spacing: 12) {
            Capi(pose: .comemorando, size: 190, background: Tone.accent.soft)
                .hop(on: finished)
                .entrance(0)
            Text("Pausa feita.").font(.rDisplay).entrance(1)
            Text("A capi aprova. Ela não demonstra muito, mas aprova.")
                .font(.rBody)
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
            Pill(text: "\(model.breaksDone()) \(model.breaksDone() == 1 ? "pausa" : "pausas") hoje", tone: .warm)
            Text("Fechando em 3 segundos…").font(.rCallout).foregroundStyle(Palette.textSecondary)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
        .sensoryFeedback(.levelChange, trigger: finished)
        .padding(.vertical, 12)
    }

    private func finish() {
        guard !finished, !finishing else { return }
        finishing = true
        model.logBreak(kind, .done)
        Task {
            // Na água, deixa o copo encher antes de trocar pra comemoração.
            if kind == .water { try? await Task.sleep(for: .milliseconds(700)) }
            finished = true
            try? await Task.sleep(for: .seconds(3))
            close()
        }
    }

    private func close() {
        model.windows.close(.breakSession(kind))
    }
}

// MARK: - Respiro

private struct BreatheExercise: View {
    let onFinish: () -> Void
    @State private var start = Date()

    private static let phases: [(name: String, seconds: Double)] = [("Inspire", 4), ("Segure", 4), ("Solte", 6)]
    private static let cycle = 14.0
    private static let rounds = 3

    private struct Frame {
        var round: Int
        var phase: Int
        var remaining: Int
        var expansion: Double
        var ended: Bool
    }

    private func frame(at elapsed: TimeInterval) -> Frame {
        let ended = elapsed >= Self.cycle * Double(Self.rounds)
        let t = ended ? Self.cycle - 0.01 : elapsed.truncatingRemainder(dividingBy: Self.cycle)
        let round = min(Self.rounds, Int(elapsed / Self.cycle) + 1)
        var acc = 0.0
        for (i, p) in Self.phases.enumerated() where t < acc + p.seconds {
            let local = t - acc
            let progress = local / p.seconds
            let expansion: Double = switch i {
            case 0: progress
            case 1: 1
            default: 1 - progress
            }
            return Frame(round: round, phase: i, remaining: Int((p.seconds - local).rounded(.up)),
                         expansion: expansion, ended: ended)
        }
        return Frame(round: round, phase: 2, remaining: 0, expansion: 0, ended: ended)
    }

    var body: some View {
        TimelineView(.animation) { context in
            let f = frame(at: context.date.timeIntervalSince(start))
            VStack(spacing: 20) {
                VStack(spacing: 4) {
                    Text("\(Self.phases[f.phase].name)…").font(.rDisplay)
                    Text("Rodada \(f.round) de \(Self.rounds) · acompanhe o círculo")
                        .font(.rBody)
                        .foregroundStyle(Palette.textSecondary)
                }
                ZStack {
                    Circle().fill(Tone.breathe.soft)
                    Circle().strokeBorder(Tone.breathe.color.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                    Circle()
                        .fill(Tone.breathe.color.opacity(0.18))
                        .overlay(Circle().strokeBorder(Tone.breathe.color.opacity(0.6), lineWidth: 1.5))
                        .frame(width: 150 + 60 * f.expansion)
                    Circle()
                        .fill(Tone.breathe.color)
                        .overlay(Circle().strokeBorder(Palette.ink, lineWidth: 1.5))
                        .frame(width: 96 + 50 * f.expansion)
                    Text("\(f.remaining)")
                        .font(.rNumberLarge)
                        .foregroundStyle(Palette.onAccent)
                }
                .frame(width: 240, height: 240)
                HStack(spacing: 6) {
                    ForEach(Self.phases.indices, id: \.self) { i in
                        let active = i == f.phase
                        Text("\(Self.phases[i].name.lowercased()) \(Int(Self.phases[i].seconds))s")
                            .font(.rCallout)
                            .foregroundStyle(active ? Tone.breathe.color : Palette.textTertiary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(active ? Tone.breathe.soft : Palette.surface, in: Capsule())
                            .overlay(Capsule().strokeBorder(Palette.border.opacity(active ? 1 : 0.25), lineWidth: 1.5))
                    }
                }
            }
            .onChange(of: f.ended) { _, ended in
                if ended { onFinish() }
            }
        }
    }
}

// MARK: - Olhos

private struct EyesExercise: View {
    let onFinish: () -> Void
    @State private var start = Date()
    private static let duration = 20.0

    var body: some View {
        TimelineView(.animation) { context in
            let elapsed = min(Self.duration, context.date.timeIntervalSince(start))
            let left = Int((Self.duration - elapsed).rounded(.up))
            VStack(spacing: 20) {
                VStack(spacing: 4) {
                    Text("Olhe para longe").font(.rDisplay)
                    Text("Algo a uns 6 metros: a janela, uma parede, o fim do corredor. A capi já está olhando.")
                        .font(.rBody)
                        .foregroundStyle(Palette.textSecondary)
                        .multilineTextAlignment(.center)
                }
                ZStack {
                    Circle().fill(Tone.eyes.soft)
                    Circle()
                        .trim(from: 0, to: elapsed / Self.duration)
                        .stroke(Tone.eyes.color, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(7)
                    Circle().fill(Palette.surface).padding(16)
                        .overlay(Circle().strokeBorder(Palette.border, lineWidth: 1.5).padding(16))
                    Circle().strokeBorder(Palette.border, lineWidth: 1.5)
                    VStack(spacing: -6) {
                        Capi(pose: .boa, size: 130, background: nil)
                        Text("\(left)s").font(.rTitle).monospacedDigit().foregroundStyle(Tone.eyes.color)
                    }
                    .offset(y: -4)
                }
                .frame(width: 210, height: 210)
                Text("Regra 20-20-20: a cada 20 minutos de tela, 20 segundos olhando a 6 metros.")
                    .font(.rCallout)
                    .multilineTextAlignment(.center)
                    .card(fill: Tone.eyes.soft, padding: 10)
            }
            .onChange(of: elapsed >= Self.duration) { _, ended in
                if ended { onFinish() }
            }
        }
    }
}

// MARK: - Água

private struct WaterExercise: View {
    let onFinish: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        let glasses = model.today.waterGlasses
        let goal = max(1, model.prefs.waterGoal)
        VStack(spacing: 18) {
            Capi(pose: .pausa, size: 170, background: Tone.water.soft)
                .hop(on: glasses)
            VStack(spacing: 4) {
                Text("Hora da água").font(.rDisplay)
                Text(model.activeMinutes >= 10
                     ? "\(Fmt.minutes(model.activeMinutes)) sem pausa. A capi já está no ofurô: levante, encha o copo e volte."
                     : "A capi já está no ofurô. Levante, encha o copo e volte.")
                    .font(.rBody)
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)
            }
            VStack(spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(glasses)").font(.rNumberLarge).contentTransition(.numericText())
                    Text("de \(goal) copos").font(.rBodyEmphasis).foregroundStyle(Palette.textSecondary)
                }
                .animation(Motion.pop, value: glasses)
                HStack(spacing: 6) {
                    ForEach(0..<goal, id: \.self) { i in
                        Cup(filled: i < glasses)
                    }
                }
                .sensoryFeedback(.levelChange, trigger: glasses)
                .accessibilityElement()
                .accessibilityLabel("\(glasses) de \(goal) copos")

                HStack(spacing: 16) {
                    roundButton("minus") { model.adjustWater(-1) }
                    Text("Copos de 250 ml").font(.rCallout).foregroundStyle(Palette.textSecondary)
                    roundButton("plus") { model.adjustWater(1) }
                }
            }
            Button("Bebi um copo ✓", action: onFinish)
                .buttonStyle(.r(.primary, fullWidth: true))
                .keyboardShortcut(.defaultAction)
        }
    }

    private func roundButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
                .frame(width: 30, height: 30)
                .background(Palette.surface, in: Circle())
                .overlay(Circle().strokeBorder(Palette.border, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

/// Copo que enche de baixo pra cima com uma mola.
private struct Cup: View {
    let filled: Bool
    var delay: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 9, bottomTrailingRadius: 9, topTrailingRadius: 4)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            shape.fill(Palette.surface)
            Rectangle()
                .fill(Tone.water.color)
                .frame(height: filled ? 36 : 0)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Palette.border, lineWidth: 1.5))
        .frame(width: 26, height: 36)
        .scaleEffect(filled && !reduceMotion ? 1 : 0.96, anchor: .bottom)
        .animation(reduceMotion ? .default : Motion.pop.delay(delay), value: filled)
    }
}
