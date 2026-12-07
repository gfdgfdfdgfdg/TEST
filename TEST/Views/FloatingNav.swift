import SwiftUI

enum NavTab: String, CaseIterable, Identifiable {
    case home
    case explore
    case favorites
    case cart

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .explore: return "Explore"
        case .favorites: return "Saved"
        case .cart: return "Cart"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .explore: return "square.grid.2x2"
        case .favorites: return "heart"
        case .cart: return "bag"
        }
    }
}

struct FloatingNav: View {
    @Binding var active: NavTab
    let cartCount: Int
    var onSelect: (NavTab) -> Void

    @Namespace private var indicator

    var body: some View {
        HStack(spacing: 4) {
            ForEach(NavTab.allCases) { tab in
                Button {
                    onSelect(tab)
                } label: {
                    ZStack {
                        if active == tab {
                            Capsule()
                                .fill(Color.emerald.opacity(0.14))
                                .overlay(
                                    Capsule().strokeBorder(Color.emerald.opacity(0.40), lineWidth: 0.8)
                                )
                                .matchedGeometryEffect(id: "nav.indicator", in: indicator)
                        }
                        HStack(spacing: 7) {
                            icon(for: tab)
                            if active == tab {
                                Text(tab.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .transition(.opacity)
                            }
                        }
                        .foregroundStyle(active == tab ? Color.emerald : Color.mutedSilver)
                    }
                    .frame(height: 44)
                    .frame(maxWidth: .infinity)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("nav.\(tab.rawValue)")
                .accessibilityLabel(tab.title)
            }
        }
        .padding(6)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.55), radius: 24, y: 10)
        }
        .padding(.horizontal, 26)
        .padding(.bottom, 6)
        .animation(.spring(response: 0.42, dampingFraction: 0.8), value: active)
    }

    @ViewBuilder
    private func icon(for tab: NavTab) -> some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: tab.icon)
                .font(.system(size: 15, weight: .semibold))
            if tab == .cart && cartCount > 0 {
                Text("\(cartCount)")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.obsidian)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(Color.emerald))
                    .offset(x: 9, y: -8)
                    .contentTransition(.numericText())
            }
        }
    }
}
