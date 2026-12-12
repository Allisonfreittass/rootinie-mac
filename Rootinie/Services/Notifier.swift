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
        guard let raw = response.notification.request.content.userInfo["kind"] as? String,
              let kind = BreakKind(rawValue: raw) else { return }
        await MainActor.run {
            self.onAction?(action, kind)
        }
    }
}
