import SwiftUI

struct CollectionSection: View {
    var onSelect: (Product) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            SectionHeader(
                eyebrow: "THE COLLECTION",
                title: "Engineered objects",
                subtitle: "Six pieces. One material language: titanium, smoked glass, emerald light."
            )
            .padding(.horizontal, Brand.screenPadding)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 14) {
                    ForEach(Catalog.products) { product in
                        ProductCard(product: product, layout: .carousel, onSelect: onSelect)
                            .frame(width: 254)
                    }
                }
                .padding(.horizontal, Brand.screenPadding)
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)

            SectionHeader(
                eyebrow: "ALL PRODUCTS",
                title: "Complete lineup",
                subtitle: "Every object is a finished concept — tap to inspect."
            )
            .padding(.horizontal, Brand.screenPadding)
            .padding(.top, 10)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 14),
                    GridItem(.flexible(), spacing: 14)
                ],
                spacing: 14
            ) {
                ForEach(Catalog.products) { product in
                    ProductCard(product: product, layout: .grid, onSelect: onSelect)
                }
            }
            .padding(.horizontal, Brand.screenPadding)
        }
    }
}

// MARK: - Card

struct ProductCard: View {
    enum Layout {
        case carousel
        case grid
    }

    let product: Product
    let layout: Layout
    var onSelect: (Product) -> Void

    @EnvironmentObject private var store: AppStore

    private var imageHeight: CGFloat {
        layout == .carousel ? 166 : 130
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                onSelect(product)
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.black.opacity(0.38))
                        Image(product.imageName)
                            .resizable()
                            .scaledToFit()
                            .padding(6)
                    }
                    .frame(height: imageHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(product.name)
                            .font(.system(size: layout == .carousel ? 15 : 13, weight: .semibold))
                            .tracking(0.2)
                            .foregroundStyle(Color.softWhite)
                        Text(product.tagline)
                            .font(.system(size: 11))
                            .foregroundStyle(Color.mutedSilver)
                            .lineLimit(1)
                        HStack {
                            PriceLabel(price: product.price, size: layout == .carousel ? 15 : 13)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Color.emerald)
                        }
                        .padding(.top, 3)
                    }
                }
                .padding(11)
                .glassPanel(cornerRadius: 22)
            }
            .buttonStyle(PressableStyle())
            .accessibilityIdentifier("product-\(product.id)")

            FavoriteButton(isFavorite: store.isFavorite(product.id)) {
                store.toggleFavorite(product.id)
            }
            .accessibilityIdentifier("favorite-\(product.id)")
            .padding(9)
        }
    }
}

// MARK: - Favorite control

struct FavoriteButton: View {
    let isFavorite: Bool
    var size: CGFloat = 32
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(isFavorite ? Color.emerald : Color.softWhite.opacity(0.72))
                .frame(width: size, height: size)
                .background(Circle().fill(.ultraThinMaterial))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8))
                .symbolEffect(.bounce, value: isFavorite)
        }
        .buttonStyle(PressableStyle(scale: 0.86))
        .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
    }
}
