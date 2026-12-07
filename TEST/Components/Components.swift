import SwiftUI
import UIKit

// MARK: - Motion

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.965

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

enum Haptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - Brand mark

struct TestMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let bar = CGRect(
            x: rect.minX + w * 0.06, y: rect.minY + h * 0.12,
            width: w * 0.88, height: h * 0.17
        )
        path.addRoundedRect(in: bar, cornerSize: CGSize(width: h * 0.055, height: h * 0.055))
        let stem = CGRect(
            x: rect.minX + w * 0.415, y: rect.minY + h * 0.23,
            width: w * 0.17, height: h * 0.66
        )
        path.addRoundedRect(in: stem, cornerSize: CGSize(width: h * 0.055, height: h * 0.055))
        return path
    }
}

// MARK: - Header icon button

struct IconButton: View {
    let system: String
    var badge: Int = 0
    var identifier: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8))
                Image(systemName: system)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.softWhite)
            }
            .frame(width: 42, height: 42)
            .overlay(alignment: .topTrailing) {
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.obsidian)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.emerald))
                        .offset(x: 5, y: -3)
                        .contentTransition(.numericText())
                        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: badge)
                }
            }
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier(identifier ?? system)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let eyebrow: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(eyebrow)
                .font(.system(size: 10, weight: .semibold))
                .tracking(2.6)
                .foregroundStyle(Color.emerald)
            Text(title)
                .font(.system(size: 26, weight: .bold, design: .default))
                .tracking(-0.4)
                .foregroundStyle(Color.softWhite)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Color.mutedSilver)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Toast

struct ToastOverlay: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack {
            if let toast = store.toast {
                HStack(spacing: 10) {
                    Image(systemName: toast.icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.emerald)
                    Text(toast.text)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.softWhite)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(Capsule().fill(.ultraThinMaterial))
                .overlay(Capsule().strokeBorder(Color.emerald.opacity(0.35), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.55), radius: 20, y: 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .padding(.top, 10)
                .accessibilityIdentifier("toast")
            }
            Spacer()
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: store.toast)
        .allowsHitTesting(false)
    }
}

// MARK: - Small pieces

struct Pill: View {
    let text: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon).font(.system(size: 9, weight: .bold))
            }
            Text(text)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.1)
        }
        .foregroundStyle(Color.softWhite.opacity(0.85))
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.white.opacity(0.06)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.1), lineWidth: 0.8))
    }
}

struct PriceLabel: View {
    let price: Int
    var size: CGFloat = 15

    var body: some View {
        Text(price, format: .currency(code: "USD").precision(.fractionLength(0)))
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.softWhite)
            .monospacedDigit()
    }
}

struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var identifier: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .bold))
                }
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(Color.obsidian)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(Capsule().fill(Brand.emeraldGradient))
            .shadow(color: Color.emerald.opacity(0.35), radius: 18, y: 6)
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier(identifier ?? title)
    }
}

// MARK: - Screen background

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.obsidian, Color.deepGraphite, Color.obsidian],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [Color.emerald.opacity(0.13), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 520
            )
            RadialGradient(
                colors: [Color.darkEmerald.opacity(0.22), .clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 480
            )
        }
        .ignoresSafeArea()
    }
}
