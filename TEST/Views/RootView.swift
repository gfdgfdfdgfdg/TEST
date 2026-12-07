import SwiftUI

enum AppAnchor {
    static let hero = "anchor.hero"
    static let explore = "anchor.explore"
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var route: Route?
    @State private var activeTab: NavTab = .home
    @State private var showLaunch = true
    @State private var contentVisible = false
    @State private var scrollOffset: CGFloat = 0

    enum Route: Identifiable {
        case detail(Product)
        case favorites
        case cart

        var id: String {
            switch self {
            case .detail(let product): return "detail-\(product.id)"
            case .favorites: return "favorites"
            case .cart: return "cart"
            }
        }
    }

    var body: some View {
        ZStack {
            AppBackground()

            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        HeroSection(product: Catalog.products[0], parallax: scrollOffset) {
                            open(.detail(Catalog.products[0]))
                        }
                        .id(AppAnchor.hero)

                        CollectionSection { product in
                            open(.detail(product))
                        }
                        .id(AppAnchor.explore)
                        .padding(.top, 44)

                        FooterView()
                            .padding(.top, 48)
                    }
                    .padding(.bottom, 132)
                    .background(
                        GeometryReader { geo in
                            Color.clear.preference(
                                key: ScrollOffsetKey.self,
                                value: geo.frame(in: .named("rootScroll")).minY
                            )
                        }
                    )
                }
                .coordinateSpace(name: "rootScroll")
                .onPreferenceChange(ScrollOffsetKey.self) { scrollOffset = $0 }
                .safeAreaInset(edge: .top, spacing: 0) {
                    HeaderBar(
                        favoritesCount: store.favorites.count,
                        cartCount: store.cartCount,
                        onFavorites: { open(.favorites) },
                        onCart: { open(.cart) }
                    )
                }
                .overlay(alignment: .bottom) {
                    FloatingNav(active: $activeTab, cartCount: store.cartCount) { tab in
                        handle(tab, proxy: proxy)
                    }
                }
            }
            .opacity(contentVisible ? 1 : 0)

            ToastOverlay()

            if showLaunch {
                LaunchOverlay()
                    .transition(.opacity)
                    .zIndex(4)
            }
        }
        .sheet(item: $route) { destination in
            switch destination {
            case .detail(let product):
                ProductDetailView(product: product)
            case .favorites:
                FavoritesSheet()
            case .cart:
                CartSheet()
            }
        }
        .onAppear(perform: start)
    }

    private func start() {
        withAnimation(.easeOut(duration: 0.5)) { contentVisible = true }
        let delay = reduceMotion ? 0.4 : 1.0
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            withAnimation(.easeInOut(duration: 0.45)) { showLaunch = false }
        }
    }

    private func open(_ destination: Route) {
        Haptics.impact(.light)
        route = destination
    }

    private func handle(_ tab: NavTab, proxy: ScrollViewProxy) {
        Haptics.selection()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { activeTab = tab }
        switch tab {
        case .home:
            withAnimation(.easeInOut(duration: 0.5)) { proxy.scrollTo(AppAnchor.hero, anchor: .top) }
        case .explore:
            withAnimation(.easeInOut(duration: 0.5)) { proxy.scrollTo(AppAnchor.explore, anchor: .top) }
        case .favorites:
            open(.favorites)
        case .cart:
            open(.cart)
        }
    }
}

// MARK: - Header

struct HeaderBar: View {
    let favoritesCount: Int
    let cartCount: Int
    var onFavorites: () -> Void
    var onCart: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                TestMark()
                    .fill(Brand.titaniumGradient)
                    .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text("TEST")
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(4.5)
                        .foregroundStyle(Color.softWhite)
                    Text("TECHNOLOGY COLLECTION")
                        .font(.system(size: 7, weight: .semibold))
                        .tracking(1.6)
                        .foregroundStyle(Color.mutedSilver)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("TEST Technology Collection")

            Spacer(minLength: 8)

            IconButton(system: "heart", badge: favoritesCount,
                       identifier: "header.favorites", action: onFavorites)
            IconButton(system: "bag", badge: cartCount,
                       identifier: "header.cart", action: onCart)
        }
        .padding(.horizontal, Brand.screenPadding)
        .padding(.vertical, 8)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Color.obsidian.opacity(0.45))
                .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 0.5)
        }
    }
}

// MARK: - Footer

struct FooterView: View {
    var body: some View {
        VStack(spacing: 12) {
            TestMark()
                .fill(Brand.titaniumGradient)
                .frame(width: 32, height: 32)
            Text("TEST")
                .font(.system(size: 12, weight: .bold))
                .tracking(7)
                .foregroundStyle(Color.softWhite)
            Text("An independent concept capsule.\nNo servers. No tracking. Just objects.")
                .font(.system(size: 12))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.mutedSilver)
                .lineSpacing(3)
            Text("v1.0.0 · Designed in the dark")
                .font(.system(size: 10, weight: .medium))
                .tracking(0.6)
                .foregroundStyle(Color.mutedSilver.opacity(0.7))
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .glassPanel(cornerRadius: 30)
        .padding(.horizontal, Brand.screenPadding)
    }
}

// MARK: - Launch

struct LaunchOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = false

    var body: some View {
        ZStack {
            Color.obsidian.ignoresSafeArea()

            VStack(spacing: 18) {
                TestMark()
                    .fill(Brand.titaniumGradient)
                    .frame(width: 62, height: 62)
                    .shadow(color: Color.emerald.opacity(0.45), radius: 34)
                    .scaleEffect(phase || reduceMotion ? 1 : 0.84)
                    .opacity(phase || reduceMotion ? 1 : 0)

                Text("TEST")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(9)
                    .foregroundStyle(Color.softWhite)
                    .opacity(phase ? 1 : 0.15)

                Capsule()
                    .fill(Brand.emeraldGradient)
                    .frame(width: phase ? 58 : 10, height: 2)
                    .opacity(0.9)
            }
        }
        .task {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.82)) {
                phase = true
            }
        }
        .accessibilityHidden(true)
    }
}
