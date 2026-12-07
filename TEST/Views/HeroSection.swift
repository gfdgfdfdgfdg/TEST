import SwiftUI

struct HeroSection: View {
    let product: Product
    var parallax: CGFloat = 0
    var onExplore: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.emerald.opacity(0.30), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 210
                        )
                    )
                    .frame(width: 420, height: 420)
                    .blur(radius: 20)

                Image("HeroObsidian")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .scaleEffect(1.03)
                    .offset(y: reduceMotion ? 0 : (floating ? -9 : 7))
                    .shadow(color: .black.opacity(0.65), radius: 34, y: 26)
                    .accessibilityHidden(true)
            }
            .frame(height: 398)
            .offset(y: reduceMotion ? 0 : parallax * 0.10)

            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 8) {
                    Pill(text: "NEW RELEASE", icon: "sparkle")
                    Pill(text: product.collection.uppercased())
                }

                Text("Experience the\nFuture.")
                    .font(.system(size: 45, weight: .heavy))
                    .tracking(-1.6)
                    .lineSpacing(-4)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.softWhite, Color(hex: "C7D0DA")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                Text("An independent capsule of premium objects — machined titanium, emerald light, made to be touched.")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.mutedSilver)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 14) {
                    Button(action: onExplore) {
                        HStack(spacing: 10) {
                            Text("Explore Product")
                                .font(.system(size: 14, weight: .semibold))
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(Color.obsidian)
                        .padding(.horizontal, 22)
                        .frame(height: 50)
                        .background(Capsule().fill(Brand.emeraldGradient))
                        .shadow(color: Color.emerald.opacity(0.38), radius: 22, y: 8)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityIdentifier("hero.explore")

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(Catalog.products.count) OBJECTS")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.4)
                            .foregroundStyle(Color.softWhite.opacity(0.85))
                        Text("EST. 2026")
                            .font(.system(size: 9, weight: .medium))
                            .tracking(1.4)
                            .foregroundStyle(Color.mutedSilver)
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, Brand.screenPadding)
            .padding(.bottom, 8)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 4.4).repeatForever(autoreverses: true)) {
                floating = true
            }
        }
    }
}
