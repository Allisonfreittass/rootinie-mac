#if os(iOS)
import SwiftUI
import UIKit

/// Ajustes no iPhone: uma lista só, com uma linha de explicação em cada opção.
struct SettingsScreen: View {
    @Environment(AppModel.self) private var model
    /// Fecha a folha de ajustes.
    var onDone: () -> Void = {}

    private let intervals = [20, 30, 40, 45, 60, 90, 120, 180]
    private let focusOptions = [25, 45, 60, 90, 120]

    var body: some View {
        @Bindable var prefs = model.prefs
        NavigationStack {
            Form {
                Section {
                    TextField("Seu nome ou apelido", text: $prefs.name)
                        .textContentType(.givenName)
                } header: {
                    Text("Nome")
                } footer: {
                    Text("Como a capi chama você no bom dia e no fim do dia.")
                }

                Section {
                    DatePicker("Início do dia", selection: time($prefs.morningMinutes), displayedComponents: .hourAndMinute)
                    DatePicker("Fim do dia", selection: time($prefs.endOfDayMinutes), displayedComponents: .hourAndMinute)
                    Toggle("Pular sábados e domingos", isOn: $prefs.skipWeekends)
                } header: {
                    Text("Horário de trabalho")
                } footer: {
                    Text("O bom dia e o fim do dia avisam nesses horários, e os lembretes de pausa só aparecem entre eles.")
                }

                Section {
                    ForEach(BreakKind.allCases) { kind in
                        ReminderRow(kind: kind, intervals: intervals)
                    }
                } header: {
                    Text("Pausas")
                }

                Section {
                    Picker("Meta diária de água", selection: $prefs.waterGoal) {
                        ForEach([4, 6, 8, 10, 12], id: \.self) { n in
                            Text("\(n) copos").tag(n)
                        }
                    }
                    Picker("Duração do modo foco", selection: $prefs.focusMinutes) {
                        ForEach(focusOptions, id: \.self) { Text(Fmt.minutes($0)).tag($0) }
                    }
                } footer: {
                    Text("Cada copo conta como 250 ml. Durante o foco nenhum lembrete aparece; no fim, vem um minuto de respiração.")
                }

                Section {
                    Toggle("Tocar som", isOn: $prefs.sound)
                    Button("Notificações do iPhone…") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                } header: {
                    Text("Notificações")
                } footer: {
                    Text("Estilo dos alertas e o modo Foco do iPhone ficam nos Ajustes do sistema.")
                }

                Section {
                    VStack(spacing: 8) {
                        Capi(pose: .sentada, size: 96)
                        Text("Rootinie").font(.rTitle)
                        Text(version).font(.footnote).foregroundStyle(.secondary)
                        Text("Seus dados ficam só neste iPhone.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.window.ignoresSafeArea())
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK", action: onDone)
                }
            }
        }
        .onChange(of: prefs.morningMinutes) { model.rescheduleReminders() }
        .onChange(of: prefs.endOfDayMinutes) { model.rescheduleReminders() }
        .onChange(of: prefs.skipWeekends) { model.rescheduleReminders() }
        .onChange(of: prefs.sound) { model.rescheduleReminders() }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "Versão \(short) (\(build))"
    }

    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { DayKey.at(minutes: minutes.wrappedValue) },
            set: { minutes.wrappedValue = DayKey.minutes(of: $0) }
        )
    }
}

private struct ReminderRow: View {
    @Environment(AppModel.self) private var model
    let kind: BreakKind
    let intervals: [Int]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: Binding(
                get: { model.prefs.isEnabled(kind) },
                set: { model.prefs.setEnabled(kind, $0); model.rescheduleReminders() }
            )) {
                HStack(spacing: 12) {
                    IconChip(symbol: kind.symbol, tone: kind.tone, size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(kind.title)
                        Text(kind.detail).font(.footnote).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if model.prefs.isEnabled(kind) {
                Picker("Intervalo", selection: Binding(
                    get: { model.prefs.interval(kind) },
                    set: { model.prefs.setInterval(kind, $0); model.rescheduleReminders() }
                )) {
                    ForEach(intervals, id: \.self) { Text("A cada \(Fmt.minutes($0))").tag($0) }
                }
                .padding(.leading, 42)
            }
        }
        .padding(.vertical, 4)
        .animation(Motion.press, value: model.prefs.isEnabled(kind))
    }
}
#endif
