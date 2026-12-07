import SwiftUI

// MARK: - Brand palette

extension Color {
    init(hex: String) {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        var raw: UInt64 = 0
        Scanner(string: value).scanHexInt64(&raw)

        let r, g, b, a: Double
        if value.count == 8 {
            r = Double((raw >> 24) & 0xFF) / 255
            g = Double((raw >> 16) & 0xFF) / 255
            b = Double((raw >> 8) & 0xFF) / 255
            a = Double(raw & 0xFF) / 255
        } else {
            r = Double((raw >> 16) & 0xFF) / 255
            g = Double((raw >> 8) & 0xFF) / 255
            b = Double(raw & 0xFF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    static let obsidian = Color(hex: "08090B")
    static let deepGraphite = Color(hex: "111417")
    static let titanium = Color(hex: "24292F")
    static let emerald = Color(hex: "00DFA2")
    static let darkEmerald = Color(hex: "006B50")
    static let softWhite = Color(hex: "F5F7FA")
    static let mutedSilver = Color(hex: "8A919B")
}

enum Brand {
    static let screenPadding: CGFloat = 20
    static let cardRadius: CGFloat = 24
    static let sectionSpacing: CGFloat = 40

    static var emeraldGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "3CFFC6"), Color.emerald, Color(hex: "009E74")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var titaniumGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "C6CDD6"), Color(hex: "7C848E"), Color(hex: "343A42")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var surfaceGradient: LinearGradient {
        LinearGradient(
            colors: [Color.white.opacity(0.07), Color.white.opacity(0.015)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Scroll offset

struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Shared modifiers

extension View {
    func glassPanel(cornerRadius: CGFloat = Brand.cardRadius, stroke: Double = 0.16) -> some View {
        self.background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Brand.surfaceGradient)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(stroke), Color.white.opacity(0.02)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.8
                        )
                )
        )
    }

    func emeraldGlow(radius: CGFloat = 30, opacity: Double = 0.35) -> some View {
        shadow(color: Color.emerald.opacity(opacity), radius: radius, x: 0, y: 0)
    }
}
