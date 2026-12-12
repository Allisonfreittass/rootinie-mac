import SwiftUI

// Componentes da página Fundamentos do Figma: Button, Pill, MoodOption, chip de ícone, card e campo.

/// Recorte de papel: contorno de tinta de 1.5 e, opcionalmente, a sombra seca embaixo.
struct PaperShape: ViewModifier {
    var fill: Color
    var radius: CGFloat = 14
    var lifted = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                ZStack {
                    if lifted { shape.fill(Palette.ink).offset(y: 3) }
                    shape.fill(fill)
                }
            }
            .overlay(shape.strokeBorder(Palette.border, lineWidth: 1.5))
    }
}

extension View {
    func paper(_ fill: Color = Palette.surface, radius: CGFloat = 14, lifted: Bool = false) -> some View {
        modifier(PaperShape(fill: fill, radius: radius, lifted: lifted))
    }
}

struct CardModifier: ViewModifier {
    var fill: Color
    var stroke: Bool
    var padding: CGFloat
    var lifted: Bool

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(PaperShape(fill: fill, radius: 14, lifted: lifted && stroke))
    }
}

extension View {
    func card(fill: Color = Palette.surface, stroke: Bool = true, padding: CGFloat = 14, lifted: Bool = false) -> some View {
        modifier(CardModifier(fill: fill, stroke: stroke, padding: padding, lifted: lifted))
    }
}

/// A capi em um dos estados desenhados (Assets › Capi).
/// Respira devagar (escala uniforme, nunca estica só num eixo), dá um pulinho quando clicada
/// e troca de pose com um cross-fade.
struct Capi: View {
    enum Pose: String { case boa, focada, pausa, sentada, dormindo, comemorando }

    let pose: Pose
    var size: CGFloat = 92
    var background: Color? = Palette.subtle
    var breathes = true

    @State private var taps = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let background {
                RoundedRectangle(cornerRadius: size * 0.18, style: .continuous).fill(background)
            }
            drawing
                .id(pose)
                .transition(.opacity.combined(with: .scale(scale: 0.92, anchor: .bottom)))
        }
        .frame(width: size, height: size)
        .overlay {
            if background != nil {
                RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                    .strokeBorder(Palette.border, lineWidth: 1.5)
            }
        }
        .animation(Motion.settle, value: pose)
        .contentShape(Rectangle())
        .onTapGesture { taps += 1 }
        .accessibilityHidden(true)
    }

    private var drawing: some View {
        Image("Capi/\(pose.rawValue)")
            .resizable()
            .interpolation(.high)
            .aspectRatio(1, contentMode: .fit)
            .frame(width: size, height: size)
            .phaseAnimator(breathes && !reduceMotion ? [false, true] : [false]) { view, inhale in
                view.scaleEffect(inhale ? 1.025 : 1, anchor: .bottom)
            } animation: { _ in
                .easeInOut(duration: pose == .dormindo ? 2.8 : 2.2)
            }
            .hop(on: taps)
    }
}

struct IconChip: View {
    let symbol: String
    let tone: Tone
    var size: CGFloat = 32

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(tone.color)
            .frame(width: size, height: size)
            .paper(tone.soft, radius: size * 0.3)
    }
}

struct Pill: View {
    let text: String
    var tone: Tone?

    var body: some View {
        Text(text)
            .font(.rCaption)
            .foregroundStyle(tone?.color ?? Palette.textSecondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(tone?.soft ?? Palette.subtle, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.border, lineWidth: 1.5))
    }
}

struct RButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, soft, plain }

    var kind: Kind
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        RButton(configuration: configuration, kind: kind, fullWidth: fullWidth)
    }
}

/// O botão em si: precisa ser uma View pra guardar o estado de hover.
private struct RButton: View {
    let configuration: ButtonStyleConfiguration
    let kind: RButtonStyle.Kind
    let fullWidth: Bool

    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var pressed: Bool { configuration.isPressed }
    private var raised: Bool { kind == .primary && isEnabled }
    /// Quanto o botão "flutua" acima da sombra: 3 parado, 4 no hover, 1 apertado.
    private var lift: CGFloat {
        guard raised, !reduceMotion else { return 0 }
        return pressed ? 1 : (hovering ? 4 : 3)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .frame(height: 36)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background {
                if kind != .plain {
                    shape.fill(hovering && kind != .primary ? hoverFill : background)
                }
            }
            .overlay {
                if kind != .plain { shape.strokeBorder(Palette.border, lineWidth: 1.5) }
            }
            .offset(y: raised ? 3 - lift : 0)
            .background {
                if raised { shape.fill(Palette.ink).offset(y: 3) }
            }
            .scaleEffect(pressed && !reduceMotion && kind != .primary ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(shape)
            .onHover { hovering = $0 && isEnabled }
            .animation(Motion.press, value: pressed)
            .animation(Motion.press, value: hovering)
    }

    private var foreground: Color {
        switch kind {
        case .primary: Palette.onAccent
        case .secondary: Palette.textPrimary
        case .soft: Tone.accent.color
        case .plain: hovering ? Palette.textPrimary : Palette.textSecondary
        }
    }

    private var background: Color {
        switch kind {
        case .primary: Tone.accent.color
        case .secondary: Palette.surface
        case .soft: Tone.accent.soft
        case .plain: .clear
        }
    }

    private var hoverFill: Color {
        switch kind {
        case .secondary: Palette.subtle.opacity(0.6)
        default: background
        }
    }
}

extension ButtonStyle where Self == RButtonStyle {
    static func r(_ kind: RButtonStyle.Kind, fullWidth: Bool = false) -> RButtonStyle {
        RButtonStyle(kind: kind, fullWidth: fullWidth)
    }
}

/// Ícone + texto pequeno colorido ("foco de hoje"). Não usa `Label`, que entra num laço
/// de layout dentro de janelas que se ajustam ao conteúdo.
struct TagLabel: View {
    let text: String
    let symbol: String
    var tone: Tone = .accent

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 11, weight: .semibold))
            Text(text).font(.rCaption)
        }
        .foregroundStyle(tone.color)
    }
}

struct IconButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14))
                .foregroundStyle(Palette.textSecondary)
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

struct MoodOption: View {
    let mood: Mood
    let selected: Bool
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(mood.emoji)
                    .font(.system(size: 26))
                    .scaleEffect(selected ? 1.15 : (hovering ? 1.06 : 1))
                    .rotationEffect(.degrees(selected ? -6 : 0))
                Text(mood.label)
                    .font(.rCaption)
                    .foregroundStyle(selected ? Tone.accent.color : Palette.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 76)
            .paper(selected ? Tone.accent.soft : Palette.surface, radius: 12, lifted: selected)
            .offset(y: selected ? -2 : 0)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(Motion.pop, value: selected)
        .animation(Motion.press, value: hovering)
        .sensoryFeedback(.levelChange, trigger: selected) { _, now in now }
        .accessibilityLabel(mood.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct RField: View {
    let placeholder: String
    @Binding var text: String
    var multiline = false

    @FocusState private var focused: Bool

    var body: some View {
        Group {
            if multiline {
                TextField(placeholder, text: $text, axis: .vertical)
                    .lineLimit(3...6)
            } else {
                TextField(placeholder, text: $text)
            }
        }
        .textFieldStyle(.plain)
        .font(.rBody)
        .focused($focused)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(focused ? Tone.accent.color : Palette.border, lineWidth: focused ? 2 : 1.5)
        )
        .animation(Motion.press, value: focused)
    }
}

/// Moldura das janelas pequenas (bom dia, fim do dia, pausas): fundo, largura e espaço pros botões da janela.
struct WindowChrome: ViewModifier {
    var width: CGFloat
    var background: Color = Palette.window

    func body(content: Content) -> some View {
        #if os(macOS)
        content
            .padding(.horizontal, 24)
            .padding(.top, 36)
            .padding(.bottom, 24)
            .frame(width: width)
            .background(background)
            .foregroundStyle(Palette.textPrimary)
        #else
        // No iPhone a tela é uma folha: largura toda, rolagem e fundo até as bordas.
        ScrollView {
            content
                .padding(.horizontal, 22)
                .padding(.top, 28)
                .padding(.bottom, 24)
                .frame(maxWidth: width)
                .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(background.ignoresSafeArea())
        .foregroundStyle(Palette.textPrimary)
        #endif
    }
}

extension View {
    func windowChrome(width: CGFloat, background: Color = Palette.window) -> some View {
        modifier(WindowChrome(width: width, background: background))
    }
}
