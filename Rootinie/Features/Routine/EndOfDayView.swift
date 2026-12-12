import SwiftUI

/// Fim do dia: foco completado?, humor, desabafo e recado pro amanhã. Depois mostra o resumo.
struct EndOfDayView: View {
    @Environment(AppModel.self) private var model
    @State private var mood: Mood?
    @State private var journal = ""
    @State private var note = ""
    @State private var focusDone: Bool?
    @State private var saved = false

    var body: some View {
        Group {
            if saved {
                summary.transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.97)), removal: .opacity))
            } else {
                form.transition(.opacity)
            }
        }
        .windowChrome(width: 480, background: saved ? Night.bg : Palette.window)
        .animation(Motion.page, value: saved)
        .onAppear(perform: loadToday)
    }

    // MARK: Formulário

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("E aí, sobreviveu?").font(.rDisplay)
                    Text(model.today.screenTimeSec >= 30 * 60
                         ? "\(Fmt.duration(model.today.screenTimeSec)) de tela e \(model.breaksDone()) \(model.breaksDone() == 1 ? "pausa" : "pausas"). Como foi?"
                         : "Dia leve hoje 🌤️ Como foi?")
                        .font(.rBody)
                        .foregroundStyle(Palette.textSecondary)
                }
                Spacer(minLength: 0)
                Capi(pose: .pausa, size: 92)
                    .hop(on: mood)
            }
            .entrance(0)

            if let task = model.today.focusTask {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Concluiu o foco?").font(.rCaption).foregroundStyle(Tone.accent.color)
                        Text(task).font(.rBodyEmphasis).lineLimit(2)
                    }
                    Spacer(minLength: 8)
                    Button("Sim ✓") { focusDone = true }
                        .buttonStyle(.r(focusDone == true ? .primary : .secondary))
                    Button("Ainda não") { focusDone = false }
                        .buttonStyle(.r(focusDone == false ? .primary : .secondary))
                }
                .card(lifted: true)
                .animation(Motion.press, value: focusDone)
                .entrance(1)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Como foi o dia?").font(.rHeadline)
                HStack(spacing: 8) {
                    ForEach(Mood.allCases) { m in
                        MoodOption(mood: m, selected: mood == m) { mood = (mood == m ? nil : m) }
                    }
                }
            }
            .entrance(2)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Desabafo").font(.rHeadline)
                    Spacer()
                    Text("Só você vê").font(.rCallout).foregroundStyle(Palette.textSecondary)
                }
                RField(placeholder: "O que marcou o seu dia?", text: $journal, multiline: true)
            }
            .entrance(3)

            VStack(alignment: .leading, spacing: 6) {
                Text("Recado para amanhã").font(.rHeadline)
                RField(placeholder: "Algo para lembrar no bom dia", text: $note)
            }
            .entrance(4)

            Text("Só o humor já conta para a sequência. O resto é opcional.")
                .font(.rCallout)
                .foregroundStyle(Palette.textSecondary)

            Button("Salvar e encerrar 🌙", action: save)
                .buttonStyle(.r(.primary, fullWidth: true))
                .keyboardShortcut(.defaultAction)
                .disabled(mood == nil && journal.trimmed.isEmpty && note.trimmed.isEmpty)
        }
    }

    // MARK: Resumo

    private var summary: some View {
        VStack(spacing: 16) {
            Capi(pose: .dormindo, size: 180, background: Night.raised)
                .entrance(0)
            VStack(spacing: 6) {
                Text(model.prefs.name.trimmed.isEmpty ? "Boa noite" : "Boa noite, \(model.prefs.name.trimmed)")
                    .font(.rDisplay)
                    .foregroundStyle(Night.text)
                Text(model.streak > 0
                     ? "A capi já apagou. Amanhã são \(model.streak + 1) dias seguidos, se você aparecer."
                     : "A capi já apagou. A gente se vê no bom dia.")
                    .font(.rBody)
                    .foregroundStyle(Night.muted)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 8) {
                nightStat("🔥 \(model.streak)", model.streak == 1 ? "dia" : "dias")
                nightStat(Fmt.duration(model.today.screenTimeSec), "de tela")
                nightStat("\(model.breaksDone())", "pausas")
                nightStat(mood?.emoji ?? "—", mood?.label.lowercased() ?? "humor")
            }

            if !note.trimmed.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Recado para amanhã").font(.rCaption).foregroundStyle(Night.accent)
                    Text(note.trimmed).font(.rBodyEmphasis).foregroundStyle(Night.text)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Night.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Night.accent.opacity(0.5), lineWidth: 1))
            }

            Button("Boa noite, capi") { model.windows.close(.endOfDay) }
                .buttonStyle(.r(.secondary, fullWidth: true))
                .keyboardShortcut(.defaultAction)
        }
    }

    private func nightStat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.rNumber).foregroundStyle(Night.text).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.rCaption).foregroundStyle(Night.muted).lineLimit(1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Night.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Night.accent.opacity(0.5), lineWidth: 1))
    }

    private func loadToday() {
        let today = model.today
        mood = today.mood
        journal = today.journal
        note = today.tomorrowNote
        focusDone = today.focusCompleted
    }

    private func save() {
        model.saveEndOfDay(mood: mood, journal: journal, note: note, focusCompleted: focusDone)
        saved = true
    }
}
