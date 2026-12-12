import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// Espelha as coleções "Cores / Light" e "Cores / Dark" do Figma (página Fundamentos).

extension Color {
    /// Cor fixa a partir de um hexadecimal (0xRRGGBB).
    #if os(macOS)
    nonisolated private static func platformColor(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
    #else
    nonisolated private static func platformColor(_ hex: UInt32) -> UIColor {
        UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
    #endif

    nonisolated init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    /// Cor que troca sozinha entre o modo claro e o escuro do sistema.
    /// As cores claras e escuras são resolvidas pelo sistema, às vezes fora da
    /// thread principal: por isso o cálculo não depende de nenhum ator.
    nonisolated static func rootinie(light: UInt32, dark: UInt32) -> Color {
        #if os(macOS)
        Color(nsColor: NSColor(name: nil) { @Sendable appearance in
            platformColor(appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)
        })
        #else
        Color(uiColor: UIColor { @Sendable traits in
            platformColor(traits.userInterfaceStyle == .dark ? dark : light)
        })
        #endif
    }
}

// Nova cara (Figma, página "Nova cara · capivara"): papel creme, contorno de tinta, poucas cores.
// No escuro vira a "noite" verde das telas de foco e boa noite.
enum Palette {
    static let window = Color.rootinie(light: 0xF6F0E4, dark: 0x232B26)
    static let surface = Color.rootinie(light: 0xFFFCF6, dark: 0x2E3B33)
    static let subtle = Color.rootinie(light: 0xEADFC9, dark: 0x3A4A40)
    static let border = Color.rootinie(light: 0x2B2622, dark: 0x6F8576)
    static let ink = Color.rootinie(light: 0x2B2622, dark: 0x111612)
    static let textPrimary = Color.rootinie(light: 0x2B2622, dark: 0xF6F0E4)
    static let textSecondary = Color.rootinie(light: 0x7A6F63, dark: 0xC9D6CC)
    static let textTertiary = Color.rootinie(light: 0xA39787, dark: 0x8A9A8F)
    static let onAccent = Color.rootinie(light: 0xFFFCF6, dark: 0xFFFCF6)
    static let danger = Color.rootinie(light: 0xC8693F, dark: 0xE08A62)
}

/// Famílias de cor: cada uma tem o tom forte e o fundo suave.
enum Tone {
    case accent, water, eyes, breathe, warm

    var color: Color {
        switch self {
        case .accent: ToneColors.accent
        case .water: ToneColors.water
        case .eyes: ToneColors.eyes
        case .breathe: ToneColors.breathe
        case .warm: ToneColors.warm
        }
    }

    var soft: Color {
        switch self {
        case .accent: ToneColors.accentSoft
        case .water: ToneColors.waterSoft
        case .eyes: ToneColors.eyesSoft
        case .breathe: ToneColors.breatheSoft
        case .warm: ToneColors.warmSoft
        }
    }
}

private enum ToneColors {
    static let accent = Color.rootinie(light: 0x4F7A4A, dark: 0x8DBF86)
    static let accentSoft = Color.rootinie(light: 0xDFE9DA, dark: 0x34493A)
    static let water = Color.rootinie(light: 0x4A7FB0, dark: 0x82B2DE)
    static let waterSoft = Color.rootinie(light: 0xDCE8F2, dark: 0x2D4152)
    static let eyes = Color.rootinie(light: 0x7A64B8, dark: 0xAD9BE0)
    static let eyesSoft = Color.rootinie(light: 0xE6E0F2, dark: 0x3C3652)
    static let breathe = Color.rootinie(light: 0x3A8C86, dark: 0x74C2BB)
    static let breatheSoft = Color.rootinie(light: 0xD6EBE8, dark: 0x2B4744)
    static let warm = Color.rootinie(light: 0xC8693F, dark: 0xE8A07A)
    static let warmSoft = Color.rootinie(light: 0xF5E6C0, dark: 0x4A3F2A)
}

// Títulos em serifa (New York, o "Fraunces" do sistema) e o resto arredondado (SF Rounded, no lugar da Nunito).
extension Font {
    static let rDisplay = Font.system(size: 30, weight: .semibold, design: .serif)
    static let rTitle = Font.system(size: 22, weight: .semibold, design: .serif)
    static let rNumberLarge = Font.system(size: 44, weight: .heavy, design: .rounded)
    static let rNumber = Font.system(size: 18, weight: .heavy, design: .rounded)
    static let rHeadline = Font.system(size: 13, weight: .heavy, design: .rounded)
    static let rBody = Font.system(size: 13, weight: .medium, design: .rounded)
    static let rBodyEmphasis = Font.system(size: 13, weight: .bold, design: .rounded)
    static let rCallout = Font.system(size: 12, weight: .semibold, design: .rounded)
    static let rCaption = Font.system(size: 11, weight: .heavy, design: .rounded)
}
