#if os(macOS)
import AppKit
import SwiftUI

@main
struct RootinieApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            TodayPanel()
                .environment(model)
        } label: {
            MenuBarLabel()
                .environment(model)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(model)
        }
    }
}

/// A capi na barra de menu; com o modo foco ligado mostra o tempo restante.
struct MenuBarLabel: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let remaining = model.focusRemaining {
            HStack(spacing: 4) {
                Image(nsImage: MenuBarGlyph.image)
                Text(Fmt.clock(remaining)).monospacedDigit()
            }
        } else {
            Image(nsImage: MenuBarGlyph.image)
        }
    }
}

/// Silhueta monocromática (template) da capi, recortada do desenho "sentada".
/// Template deixa o macOS pintar de preto ou branco conforme a barra de menu.
enum MenuBarGlyph {
    static let image: NSImage = {
        let size = NSSize(width: 18, height: 18)
        guard let source = NSImage(named: "Capi/sentada"),
              let cg = source.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            let fallback = NSImage(systemSymbolName: "leaf", accessibilityDescription: "rootinie") ?? NSImage()
            fallback.isTemplate = true
            return fallback
        }
        // Recorte quadrado em volta do corpo (proporção do desenho de 240px).
        let w = CGFloat(cg.width), h = CGFloat(cg.height)
        let crop = CGRect(x: w * 0.165, y: h * 0.17, width: w * 0.74, height: h * 0.74)
        let head = cg.cropping(to: crop) ?? cg
        let image = NSImage(size: size, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.clip(to: rect, mask: head)
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.fill(rect)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "rootinie"
        return image
    }()
}
#endif
