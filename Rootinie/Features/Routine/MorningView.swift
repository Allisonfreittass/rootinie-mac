import SwiftUI

/// Bom dia: recado de ontem, última semana e a tarefa mais importante do dia.
struct MorningView: View {
    @Environment(AppModel.self) private var model
    @State private var focus = ""
    @State private var startFocusMode = false

    private var name: String { model.prefs.name.trimmed }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Fmt.longDate(model.now)).font(.rCaption).foregroundStyle(Palette.textSecondary)
                    Text(name.isEmpty ? "Bom dia ☀️" : "Bom dia, \(name) ☀️")
                        .font(.rDisplay)
                    Text("A capi já está de pé. Mais ou menos.")
                        .font(.rBody).foregroundStyle(Palette.textSecondary)
                    if model.streak > 0 {
                        Pill(text: "🔥 \(model.streak) \(model.streak == 1 ? "dia seguido" : "dias seguidos")", tone: .warm)
                            .padding(.top, 2)
                    }
                }
                Spacer(minLength: 0)
                Capi(pose: .sentada, size: 108)
            }
            .entrance(0)

            yesterdayCard.entrance(1)
            WeekStrip().entrance(2)

            VStack(alignment: .leading, spacing: 10) {
                Text("Qual é a tarefa mais importante hoje?").font(.rHeadline)
                RField(placeholder: "Uma linha basta", text: $focus)
                    .onSubmit(go)
                Toggle(isOn: $startFocusMode.animation(Motion.settle)) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Começar em modo foco").font(.rBodyEmphasis)
                        Text("\(Fmt.minutes(model.prefs.focusMinutes)) sem lembretes")
                            .font(.rCallout)
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(Tone.accent.color)
            }
            .entrance(3)

            HStack {
                Button("Ver depois") { model.windows.close(.morning) }
                    .buttonStyle(.r(.plain))
                Spacer()
                Button(startFocusMode ? "Começar foco 🎧" : "Bora começar 🚀", action: go)
                    .buttonStyle(.r(.primary))
                    .keyboardShortcut(.defaultAction)
                    .contentTransition(.opacity)
            }
            .entrance(4)
        }
        .windowChrome(width: 480)
        .onAppear { focus = model.today.focusTask ?? "" }
    }

    @ViewBuilder
    private var yesterdayCard: some View {
        if let note = model.yesterday?.tomorrowNote, !note.trimmed.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                TagLabel(text: "Você deixou ontem", symbol: "pencil", tone: .warm)
                Text("“\(note)”").font(.rBodyEmphasis).fixedSize(horizontal: false, vertical: true)
            }
            .card(fill: Tone.warm.soft, lifted: true)
        } else if model.isFirstDay {
            VStack(alignment: .leading, spacing: 6) {
                Text("Primeiro dia juntos 🌿").font(.rHeadline)
                Text("Abra seu editor e siga o dia. No fim, a capi pergunta como foi.")
                    .font(.rBody)
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .card(fill: Tone.accent.soft, lifted: true)
        } else {
            Text("Nenhum recado de ontem. Começo limpo ✨")
                .font(.rBody)
                .foregroundStyle(Palette.textSecondary)
                .card(fill: Palette.surface)
        }
    }

    private func go() {
        model.setFocusTask(focus)
        if startFocusMode && !focus.trimmed.isEmpty { model.startFocus() }
        model.windows.close(.morning)
    }
}

/// Os últimos 7 dias com o humor de cada um.
struct WeekStrip: View {
    @Environment(AppModel.self) private var model
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Última semana").font(.rHeadline)
                Spacer()
                if let mood = model.yesterday?.mood {
                    Text("Ontem: \(mood.emoji) \(mood.label.lowercased())").font(.rCallout).foregroundStyle(Palette.textSecondary)
                }
            }
            HStack(spacing: 6) {
                ForEach(Array(model.lastWeek.enumerated()), id: \.element.id) { index, slot in
                    VStack(spacing: 4) {
                        Text(slot.entry?.mood?.emoji ?? "·")
                            .font(.system(size: 16))
                            .foregroundStyle(Palette.textTertiary)
                            .scaleEffect(shown || reduceMotion ? 1 : 0.4)
                        Text(slot.isToday ? "Hoje" : Fmt.weekday(slot.date))
                            .font(.rCaption)
                            .foregroundStyle(slot.isToday ? Tone.accent.color : Palette.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .paper(slot.isToday ? Tone.accent.soft : Palette.surface, radius: 10, lifted: slot.isToday)
                    .animation(Motion.pop.delay(0.15 + Double(index) * 0.04), value: shown)
                }
            }
        }
        .onAppear { shown = true }
    }
}
