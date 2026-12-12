import Foundation
@preconcurrency import UserNotifications

/// Notificações nativas de pausa com ações: "Feito ✓", "Daqui a 15 min" e "Começar pausa".
final class Notifier: NSObject {
    enum Action {
        static let done = "done"
        static let snooze = "snooze"
        static let start = "start"
    }

    private static let category = "break"

    /// Chamado quando a pessoa toca na notificação ou num botão dela.
    var onAction: ((String, BreakKind) -> Void)?
    /// Chamado quando a pessoa toca num aviso de rotina (bom dia, fim do dia, fim do foco).
    var onOpen: ((AppWindow) -> Void)?

    /// Um aviso agendado com antecedência (usado no iPhone, onde o app não fica rodando).
    struct Planned {
        enum Kind { case breakTime(BreakKind), morning, endOfDay, focusDone }
        var kind: Kind
        var date: Date
    }

    private static let plannedPrefix = "plan-"

    func setUp() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let actions = [
            UNNotificationAction(identifier: Action.done, title: "Feito ✓"),
            UNNotificationAction(identifier: Action.snooze, title: "Daqui a 15 min"),
            UNNotificationAction(identifier: Action.start, title: "Começar pausa", options: [.foreground]),
        ]
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.category, actions: actions, intentIdentifiers: []),
        ])
    }

    func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func post(_ kind: BreakKind, activeMinutes: Int, sound: Bool) {
        let content = UNMutableNotificationContent()
        content.title = kind.notificationTitle
        content.body = kind.notificationBody(activeMinutes: activeMinutes)
        content.categoryIdentifier = Self.category
        content.userInfo = ["kind": kind.rawValue]
        if sound { content.sound = .default }
        let request = UNNotificationRequest(identifier: "break-\(kind.rawValue)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { _ in }
    }

    /// Troca todos os avisos agendados pelos novos. O iOS guarda no máximo 64.
    func replacePlanned(_ plan: [Planned], sound: Bool) async {
        let center = UNUserNotificationCenter.current()
        do {
            let pending = await center.pendingNotificationRequests()
            let old = pending.map(\.identifier).filter { $0.hasPrefix(Self.plannedPrefix) }
            center.removePendingNotificationRequests(withIdentifiers: old)
            for (i, item) in plan.sorted(by: { $0.date < $1.date }).prefix(60).enumerated() {
                let content = UNMutableNotificationContent()
                switch item.kind {
                case .breakTime(let kind):
                    content.title = kind.notificationTitle
                    content.body = kind.notificationBody(activeMinutes: 0)
                    content.categoryIdentifier = Self.category
                    content.userInfo = ["kind": kind.rawValue]
                case .morning:
                    content.title = "Bom dia ☀️"
                    content.body = "Qual é a tarefa mais importante hoje? A capi já está de pé."
                    content.userInfo = ["screen": "morning"]
                case .endOfDay:
                    content.title = "Fim do dia 🌙"
                    content.body = "Como foi hoje? Leva um minuto, e a capi vai dormir mais tranquila."
                    content.userInfo = ["screen": "endOfDay"]
                case .focusDone:
                    content.title = "Foco concluído 🎧"
                    content.body = "Bom trabalho. Agora um minuto de respiração."
                    content.userInfo = ["kind": BreakKind.breathe.rawValue]
                }
                if sound { content.sound = .default }
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: item.date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                try? await center.add(UNNotificationRequest(identifier: "\(Self.plannedPrefix)\(i)", content: content, trigger: trigger))
            }
        }
    }
}

extension Notifier: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let action = response.actionIdentifier
        let info = response.notification.request.content.userInfo
        if let screen = info["screen"] as? String {
            let window: AppWindow = screen == "morning" ? .morning : .endOfDay
            await MainActor.run { self.onOpen?(window) }
            return
        }
        guard let raw = response.notification.request.content.userInfo["kind"] as? String,
              let kind = BreakKind(rawValue: raw) else { return }
        await MainActor.run {
            self.onAction?(action, kind)
        }
    }
}
