import AppKit
import SwiftUI

enum AppWindow: Hashable {
    case morning
    case endOfDay
    case breakSession(BreakKind)
    /// Só pra desenvolvimento: o painel da barra de menu numa janela comum.
    case todayPreview
}

/// Abre e fecha as janelas pequenas do app. Como o Rootinie mora na barra de menu
/// (sem ícone no Dock), as janelas são criadas aqui, direto no AppKit.
final class WindowPresenter: NSObject, NSWindowDelegate {
    weak var model: AppModel?
    private var windows: [AppWindow: NSWindow] = [:]

    func show(_ kind: AppWindow) {
        guard let model else { return }
        if let existing = windows[kind] {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate()
            return
        }

        // O conteúdo já reserva espaço pros botões da janela; ignorar a área segura
        // evita um laço de layout entre a barra de título e o tamanho automático.
        let host = NSHostingController(rootView: content(for: kind).environment(model).ignoresSafeArea())
        // O preview do painel atualiza a cada segundo e não se dá bem com o ajuste automático.
        host.sizingOptions = kind == .todayPreview ? [] : [.preferredContentSize]

        let window = NSWindow(contentViewController: host)
        if kind == .todayPreview { window.setContentSize(host.view.fittingSize) }
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.moveToActiveSpace]
        window.title = title(for: kind)
        if case .breakSession = kind { window.level = .floating }
        window.delegate = self
        window.center()

        windows[kind] = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func close(_ kind: AppWindow) {
        windows[kind]?.close()
    }

    func isOpen(_ kind: AppWindow) -> Bool {
        windows[kind] != nil
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        windows = windows.filter { $0.value !== window }
    }

    @ViewBuilder
    private func content(for kind: AppWindow) -> some View {
        switch kind {
        case .morning: MorningView()
        case .endOfDay: EndOfDayView()
        case .breakSession(let breakKind): BreakSessionView(kind: breakKind)
        case .todayPreview: TodayPanel()
        }
    }

    private func title(for kind: AppWindow) -> String {
        switch kind {
        case .morning: "Bom dia"
        case .endOfDay: "Fim do dia"
        case .breakSession(let k): "Pausa · \(k.title)"
        case .todayPreview: "hoje"
        }
    }
}
