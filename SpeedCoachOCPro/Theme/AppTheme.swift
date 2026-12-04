import SwiftUI

enum AppTheme {
    static let bg = Color(hex: 0x0A0E17)
    static let card = Color(hex: 0x131A29)
    static let card2 = Color(hex: 0x1A2336)
    static let border = Color(hex: 0x26334D)
    static let text = Color(hex: 0xF1F5F9)
    static let muted = Color(hex: 0x94A3B8)
    static let accent = Color(hex: 0x00E5FF)
    static let green = Color(hex: 0x10B981)
    static let greenBright = Color(hex: 0x34D399)
    static let amber = Color(hex: 0xF59E0B)
    static let amberBright = Color(hex: 0xFBBF24)
    static let red = Color(hex: 0xFF2A3C)
    static let chartBg = Color(hex: 0x0D1320)
    static let gridLine = Color(hex: 0x1E293B)
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

struct TacticalCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 14
    var padding: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
    }
}

extension View {
    func tacticalCard(cornerRadius: CGFloat = 14, padding: CGFloat = 12) -> some View {
        modifier(TacticalCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}
