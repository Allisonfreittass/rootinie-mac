import SwiftUI

// Movimento do Rootinie. Regras:
// - toda animação responde a algo (abrir, clicar, um número mudar); nada se mexe "por enfeite",
//   exceto a respiração lenta da capi;
// - molas curtas, sem quicar demais (Apple HIG › Motion);
// - com "Reduzir movimento" ligado, tudo vira um fade simples ou some.

enum Motion {
    /// Toques e estados de botão.
    static let press = Animation.snappy(duration: 0.18)
    /// Algo entra ou muda de estado (cartões, seleção).
    static let settle = Animation.spring(duration: 0.42, bounce: 0.18)
    /// Pequena comemoração (copo cheio, pausa feita).
    static let pop = Animation.spring(duration: 0.5, bounce: 0.35)
    /// Troca de tela inteira dentro da mesma janela.
    static let page = Animation.smooth(duration: 0.35)
}

// MARK: - Entrada em sequência

/// Faz a view subir e aparecer ao abrir a janela, com um pequeno atraso por posição.
struct Entrance: ViewModifier {
    var index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 10)
            .onAppear {
                withAnimation(Motion.settle.delay(Double(index) * 0.045)) { shown = true }
            }
    }
}

extension View {
    func entrance(_ index: Int = 0) -> some View { modifier(Entrance(index: index)) }
}

// MARK: - Hover

/// Cartões clicáveis sobem 1pt e a sombra seca cresce quando o mouse passa.
struct HoverLift: ViewModifier {
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(y: hovering && !reduceMotion ? -2 : 0)
            .animation(Motion.press, value: hovering)
            .onHover { hovering = $0 }
    }
}

extension View {
    func hoverLift() -> some View { modifier(HoverLift()) }
}

// MARK: - Pulo de comemoração

/// Um pulinho com amassada no pouso. Dispara quando `trigger` muda.
struct Hop<T: Equatable>: ViewModifier {
    var trigger: T
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Values {
        var y: CGFloat = 0
        var scale: CGFloat = 1
    }

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content.keyframeAnimator(initialValue: Values(), trigger: trigger) { view, v in
                view.scaleEffect(v.scale, anchor: .bottom).offset(y: v.y)
            } keyframes: { _ in
                KeyframeTrack(\.y) {
                    SpringKeyframe(-14, duration: 0.18, spring: .snappy)
                    SpringKeyframe(0, duration: 0.22, spring: .bouncy)
                }
                KeyframeTrack(\.scale) {
                    CubicKeyframe(1.04, duration: 0.18)
                    CubicKeyframe(0.97, duration: 0.12)
                    SpringKeyframe(1, duration: 0.3, spring: .bouncy)
                }
            }
        }
    }
}

extension View {
    func hop<T: Equatable>(on trigger: T) -> some View { modifier(Hop(trigger: trigger)) }
}
