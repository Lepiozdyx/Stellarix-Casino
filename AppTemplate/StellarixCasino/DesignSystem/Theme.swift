import SwiftUI

enum Theme {
    static let spaceTop = Color(hex: 0x0A0820)
    static let spaceBottom = Color(hex: 0x1B0F3B)
    static let cyan = Color(hex: 0x00E5FF)
    static let gold = Color(hex: 0xFFC940)
    static let magenta = Color(hex: 0xFF2E9A)
    static let violet = Color(hex: 0x7B5CFF)
    static let starWhite = Color(hex: 0xEAF2FF)
    static let success = Color(hex: 0x3DFFB0)
    static let danger = Color(hex: 0xFF4D6D)
    static let textSecondary = Color(hex: 0xEAF2FF, opacity: 0.68)

    static let spaceGradient = LinearGradient(colors: [spaceTop, spaceBottom], startPoint: .top, endPoint: .bottom)
    static let goldGradient = LinearGradient(colors: [Color(hex: 0xFFF1B8), gold, Color(hex: 0xD98E00)],
                                             startPoint: .top, endPoint: .bottom)
    static let chromeGradient = AngularGradient(
        colors: [Color(hex: 0x5B6B8C), Color(hex: 0xE9F0FF), Color(hex: 0x4A3A7A), Color(hex: 0xBFD3FF), Color(hex: 0x5B6B8C)],
        center: .center)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

extension Font {
    static let stxDisplay = Font.system(.largeTitle, design: .rounded, weight: .black)
    static let stxTitle = Font.system(.title2, design: .rounded, weight: .heavy)
    static let stxHeadline = Font.system(.headline, design: .rounded, weight: .bold)
    static let stxBody = Font.system(.body, design: .default)
    static let stxCallout = Font.system(.callout, design: .default)
    static let stxCaption = Font.system(.caption, design: .rounded, weight: .semibold)
    static let stxNumber = Font.system(.title3, design: .rounded, weight: .heavy).monospacedDigit()
}

struct NeonGlow: ViewModifier {
    var color: Color
    var radius: CGFloat

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(0.9), radius: radius * 0.4)
            .shadow(color: color.opacity(0.6), radius: radius)
    }
}

struct GlassPanel: ViewModifier {
    var cornerRadius: CGFloat = 20
    var tint: Color = Theme.cyan

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial.opacity(0.35))
                    .background(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).fill(Color.white.opacity(0.04)))
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [tint.opacity(0.7), tint.opacity(0.1), Theme.magenta.opacity(0.4)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            }
    }
}

extension View {
    func neonGlow(_ color: Color, radius: CGFloat = 10) -> some View {
        modifier(NeonGlow(color: color, radius: radius))
    }

    func glassPanel(cornerRadius: CGFloat = 20, tint: Color = Theme.cyan) -> some View {
        modifier(GlassPanel(cornerRadius: cornerRadius, tint: tint))
    }

    func trackedTitle(_ tracking: CGFloat = 2) -> some View {
        self.tracking(tracking)
    }
}
