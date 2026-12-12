#if os(macOS)
import ServiceManagement
import SwiftUI

/// Ajustes (⌘,). Segue o padrão do macOS: abas com ícone, formulário agrupado
/// e uma descrição curta embaixo de cada opção.
struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("Geral", systemImage: "gearshape") { GeneralSettings().frame(height: 360) }
            Tab("Rotina", systemImage: "sun.horizon") { RoutineSettings().frame(height: 330) }
            Tab("Lembretes", systemImage: "bell") { ReminderSettings().frame(height: 560) }
            Tab("Sobre", systemImage: "info.circle") { AboutSettings().frame(height: 330) }
        }
        .frame(width: 560)
        .tint(Tone.accent.color)
    }
}

/// Título com uma linha de explicação embaixo, como nos Ajustes do Sistema.
private struct SettingLabel: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Geral

private struct GeneralSettings: View {
    @Environment(AppModel.self) private var model
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section {
                TextField(text: $prefs.name, prompt: Text("Seu nome ou apelido")) {
                    SettingLabel(title: "Nome", detail: "Como a capi chama você no bom dia e no fim do dia.")
                }
            }

            Section {
                Toggle(isOn: $launchAtLogin) {
                    SettingLabel(title: "Abrir ao iniciar sessão",
                                 detail: "O Rootinie começa junto com o Mac e fica só na barra de menu.")
                }
                .onChange(of: launchAtLogin) { _, on in
                    do {
                        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }
            }

            Section {
                Picker(selection: $prefs.waterGoal) {
                    ForEach([4, 6, 8, 10, 12], id: \.self) { n in
                        Text("\(n) copos (\(String(format: "%.1f", Double(n) * 0.25).replacingOccurrences(of: ".", with: ",")) L)").tag(n)
                    }
                } label: {
                    SettingLabel(title: "Meta diária de água", detail: "Cada copo conta como 250 ml.")
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Rotina

private struct RoutineSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section {
                DatePicker(selection: time($prefs.morningMinutes), displayedComponents: .hourAndMinute) {
                    SettingLabel(title: "Início do dia", detail: "A janela de bom dia abre neste horário.")
                }
                DatePicker(selection: time($prefs.endOfDayMinutes), displayedComponents: .hourAndMinute) {
                    SettingLabel(title: "Fim do dia", detail: "A capi pergunta como foi o seu dia.")
                }
            } header: {
                Text("Horário de trabalho")
            } footer: {
                Text("Os lembretes de pausa só aparecem entre esses dois horários.")
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle(isOn: $prefs.skipWeekends) {
                    SettingLabel(title: "Pular sábados e domingos",
                                 detail: "Sem bom dia, fim do dia nem lembretes. A sequência não é quebrada.")
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: prefs.morningMinutes) { model.rescheduleReminders() }
        .onChange(of: prefs.endOfDayMinutes) { model.rescheduleReminders() }
    }

    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { DayKey.at(minutes: minutes.wrappedValue) },
            set: { minutes.wrappedValue = DayKey.minutes(of: $0) }
        )
    }
}

// MARK: - Lembretes

private struct ReminderSettings: View {
    @Environment(AppModel.self) private var model
    private let intervals = [20, 30, 40, 45, 60, 90, 120, 180]
    private let focusOptions = [25, 45, 60, 90, 120]

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section("Pausas") {
                ForEach(BreakKind.allCases) { kind in
                    HStack(spacing: 12) {
                        IconChip(symbol: kind.symbol, tone: kind.tone, size: 28)
                        SettingLabel(title: kind.title, detail: kind.detail)
                        Spacer(minLength: 12)
                        Picker("Intervalo", selection: intervalBinding(kind)) {
                            ForEach(intervals, id: \.self) { Text("A cada \(Fmt.minutes($0))").tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 150)
                        .disabled(!prefs.isEnabled(kind))
                        .opacity(prefs.isEnabled(kind) ? 1 : 0.5)
                        Toggle(kind.title, isOn: enabledBinding(kind))
                            .labelsHidden()
                            .toggleStyle(.switch)
                    }
                    .animation(Motion.press, value: prefs.isEnabled(kind))
                }
            }

            Section("Não incomodar") {
                Toggle(isOn: $prefs.pauseWhenAway) {
                    SettingLabel(title: "Pausar quando você se afastar",
                                 detail: "Depois de 5 minutos sem usar o Mac, os lembretes esperam você voltar.")
                }
                Picker(selection: $prefs.focusMinutes) {
                    ForEach(focusOptions, id: \.self) { Text(Fmt.minutes($0)).tag($0) }
                } label: {
                    SettingLabel(title: "Duração do modo foco",
                                 detail: "Durante o foco nenhum lembrete aparece. No fim, vem um minuto de respiração.")
                }
            }

            Section("Notificações") {
                Toggle(isOn: $prefs.sound) {
                    SettingLabel(title: "Tocar som", detail: "Um aviso sonoro curto junto com cada lembrete.")
                }
                LabeledContent {
                    Button("Abrir…") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                } label: {
                    SettingLabel(title: "Notificações do macOS",
                                 detail: "Estilo dos alertas, Foco e tela bloqueada são definidos nos Ajustes do Sistema.")
                }
            }
        }
        .formStyle(.grouped)
    }

    private func enabledBinding(_ kind: BreakKind) -> Binding<Bool> {
        Binding(
            get: { model.prefs.isEnabled(kind) },
            set: {
                model.prefs.setEnabled(kind, $0)
                model.rescheduleReminders()
            }
        )
    }

    private func intervalBinding(_ kind: BreakKind) -> Binding<Int> {
        Binding(
            get: { model.prefs.interval(kind) },
            set: {
                model.prefs.setInterval(kind, $0)
                model.rescheduleReminders()
            }
        )
    }
}

// MARK: - Sobre

private struct AboutSettings: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "Versão \(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 12) {
            Capi(pose: .sentada, size: 120)
            Text("Rootinie").font(.rTitle)
            Text(version).font(.callout).foregroundStyle(.secondary)
            Text("Uma capivara que cuida de você enquanto você trabalha.\nSeus dados ficam só neste Mac.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Text("Feito com calma no Brasil 🇧🇷").font(.caption).foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
#endif
