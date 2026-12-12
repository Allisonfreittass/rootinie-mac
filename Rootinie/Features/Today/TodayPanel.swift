import SwiftUI

/// Painel "hoje": abre ao clicar na capi da barra de menu.
struct TodayPanel: View {
    @Environment(AppModel.self) private var model
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif

    @State private var editingFocus = false
    @State private var focusDraft = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header.entrance(0)
            Group {
                if model.isFocusing {
                    focusActive.transition(.asymmetric(
                        insertion: .scale(scale: 0.96, anchor: .top).combined(with: .opacity),
                        removal: .opacity))
                } else {
                    focusCard.transition(.asymmetric(
                        insertion: .scale(scale: 0.98, anchor: .top).combined(with: .opacity),
                        removal: .opacity))
                }
            }
            .entrance(1)
            breaks.entrance(2)
            stats.entrance(3)
            footer.entrance(4)
        }
        #if os(macOS)
        .padding(18)
        .frame(width: 360)
        #else
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        #endif
        .background(Palette.window)
        .foregroundStyle(Palette.textPrimary)
        .animation(Motion.settle, value: model.isFocusing)
        .animation(Motion.settle, value: editingFocus)
    }

    // MARK: Cabeçalho

    private var header: some View {
        HStack(spacing: 14) {
            Capi(pose: model.isFocusing ? .focada : .sentada, size: 84)
            VStack(alignment: .leading, spacing: 4) {
                Text(Fmt.longDate(model.now)).font(.rCaption).foregroundStyle(Palette.textSecondary)
                Text(model.greeting).font(.rTitle)
                if model.streak > 0 {
                    Pill(text: "🔥 \(model.streak) \(model.streak == 1 ? "dia seguido" : "dias seguidos")", tone: .warm)
                }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: Foco

    private var focusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TagLabel(text: "Foco de hoje", symbol: "scope")

            if let task = model.today.focusTask, !editingFocus {
                Text(task)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
                HStack(spacing: 8) {
                    Button {
                        model.startFocus()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill").font(.system(size: 10, weight: .bold))
                            Text("Iniciar foco · \(Fmt.minutes(model.prefs.focusMinutes))")
                        }
                    }
                    .buttonStyle(.r(.primary))
                    Button("Editar") {
                        focusDraft = task
                        editingFocus = true
                    }
                    .buttonStyle(.r(.plain))
                }
            } else {
                RField(placeholder: "Qual é a tarefa mais importante hoje?", text: $focusDraft)
                    .onSubmit(saveFocus)
                    .transition(.opacity)
                HStack(spacing: 8) {
                    Button("Salvar", action: saveFocus)
                        .buttonStyle(.r(.primary))
                        .disabled(focusDraft.trimmed.isEmpty)
                    if editingFocus {
                        Button("Cancelar") { editingFocus = false }.buttonStyle(.r(.plain))
                    }
                }
            }
        }
        .card(lifted: true)
    }

    private func saveFocus() {
        guard !focusDraft.trimmed.isEmpty else { return }
        model.setFocusTask(focusDraft)
        focusDraft = ""
        editingFocus = false
    }

    private var focusActive: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Capi(pose: .focada, size: 76, background: Tone.accent.soft)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Modo foco").font(.rCaption).foregroundStyle(Night.accent)
                    Text(Fmt.clock(model.focusRemaining ?? 0))
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(Motion.press, value: Int(model.focusRemaining ?? 0))
                        .foregroundStyle(Night.text)
                    if let until = model.focusUntil {
                        Text("Termina às \(until.formatted(date: .omitted, time: .shortened))")
                            .font(.rCallout).foregroundStyle(Night.muted)
                    }
                }
            }
            NightProgress(value: model.focusProgress)
            if let task = model.today.focusTask {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Focando em").font(.rCaption).foregroundStyle(Night.accent)
                    Text(task).font(.rBodyEmphasis).foregroundStyle(Night.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Night.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Night.accent.opacity(0.5), lineWidth: 1))
            }
            Text("A capi está segurando os lembretes. Quando o foco acabar, vem um minuto de respiração.")
                .font(.rCallout)
                .foregroundStyle(Night.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button("Encerrar foco") { model.endFocus(finished: false) }
                .buttonStyle(.r(.secondary, fullWidth: true))
        }
        .padding(16)
        .background(Night.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.ink, lineWidth: 1.5))
    }

    // MARK: Pausas

    private var breaks: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Pausas").font(.rHeadline)
                Spacer()
                if let next = model.nextReminder, !model.isFocusing {
                    let minutes = max(1, Int(next.date.timeIntervalSince(model.now) / 60))
                    Text(DayKey.calendar.isDate(next.date, inSameDayAs: model.now)
                         ? "Próxima: \(next.kind.name) em \(Fmt.minutes(minutes))"
                         : "Próxima: \(next.date.formatted(.dateTime.weekday(.wide).hour().minute()))")
                        .font(.rCallout)
                        .foregroundStyle(Palette.textSecondary)
                        .contentTransition(.numericText())
                        .animation(Motion.settle, value: minutes)
                }
            }
            HStack(spacing: 8) {
                BreakTile(kind: .water, value: "\(model.today.waterGlasses)/\(model.prefs.waterGoal)",
                          caption: model.today.waterGlasses == 1 ? "copo" : "copos",
                          bump: model.today.waterGlasses)
                BreakTile(kind: .eyes, value: Fmt.compact(model.minutesSinceLast(.eyes)),
                          caption: "sem descanso", bump: model.breaksDone(.eyes))
                BreakTile(kind: .breathe, value: "\(model.breaksDone(.breathe))",
                          caption: model.breaksDone(.breathe) == 1 ? "respiração" : "respirações",
                          bump: model.breaksDone(.breathe))
            }
        }
    }

    // MARK: Números

    private var stats: some View {
        HStack(spacing: 0) {
            #if os(macOS)
            stat(symbol: "display", value: Fmt.duration(model.today.screenTimeSec), label: "de tela")
            #else
            stat(symbol: "sun.horizon", value: Fmt.hhmm(model.prefs.morningMinutes), label: "início do dia")
            #endif
            stat(symbol: "checkmark", value: "\(model.breaksDone())", label: model.breaksDone() == 1 ? "pausa feita" : "pausas feitas")
            stat(symbol: "moon", value: Fmt.hhmm(model.prefs.endOfDayMinutes), label: "fim do dia")
        }
        .card(padding: 12)
    }

    private func stat(symbol: String, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.textSecondary)
                Text(value).font(.rHeadline)
                    .contentTransition(.numericText())
                    .animation(Motion.settle, value: value)
            }
            Text(label).font(.rCallout).foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Rodapé

    private var footer: some View {
        #if os(macOS)
        HStack(spacing: 2) {
            IconButton(symbol: "gearshape", help: "Ajustes…") {
                openSettings()
                NSApp.activate()
            }
            IconButton(symbol: "power", help: "Sair do Rootinie") {
                NSApp.terminate(nil)
            }
            Spacer()
            Button("Encerrar o dia 🌙") { model.windows.show(.endOfDay) }
                .buttonStyle(.r(.secondary))
        }
        #else
        Button("Encerrar o dia 🌙") { model.windows.show(.endOfDay) }
            .buttonStyle(.r(.secondary, fullWidth: true))
            .padding(.top, 4)
        #endif
    }
}

private struct BreakTile: View {
    @Environment(AppModel.self) private var model
    let kind: BreakKind
    let value: String
    let caption: String
    /// Muda quando a pausa é registrada: faz o ícone pular.
    var bump: Int

    var body: some View {
        Button {
            model.windows.show(.breakSession(kind))
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: kind.symbol)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(kind.tone.color)
                    .symbolEffect(.bounce, value: bump)
                VStack(alignment: .leading, spacing: 0) {
                    Text(value).font(.rNumber).foregroundStyle(Palette.textPrimary)
                        .contentTransition(.numericText())
                        .animation(Motion.pop, value: value)
                    Text(caption).font(.rCaption).foregroundStyle(Palette.textSecondary)
                        .lineLimit(1).minimumScaleFactor(0.85)
                }
            }
            .card(fill: kind.tone.soft, padding: 12, lifted: true)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverLift()
        .help("Começar pausa: \(kind.title.lowercased())")
    }
}

/// Cores fixas do "modo noite" (foco e boa noite): ficam iguais no claro e no escuro.
enum Night {
    static let bg = Color(hex: 0x2E3B33)
    static let raised = Color(hex: 0x3A4A40)
    static let accent = Color(hex: 0xA9D1BA)
    static let text = Color(hex: 0xFFFCF6)
    static let muted = Color(hex: 0xC9D6CC)
}

struct NightProgress: View {
    let value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Night.raised)
                Capsule().fill(Night.accent).frame(width: max(8, geo.size.width * value))
                    .animation(.linear(duration: 1), value: value)
            }
        }
        .frame(height: 10)
        .overlay(Capsule().strokeBorder(Night.accent, lineWidth: 1.5))
    }
}
