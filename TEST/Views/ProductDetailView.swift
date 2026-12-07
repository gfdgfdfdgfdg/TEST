import SwiftUI

struct ProductDetailView: View {
    let product: Product

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var colorID: String
    @State private var added = false

    init(product: Product) {
        self.product = product
        _colorID = State(initialValue: product.colors.first?.id ?? "")
    }

    private var selectedColor: ProductColor {
        product.colors.first { $0.id == colorID }
            ?? product.colors.first
            ?? ProductColor(id: "default", name: "Obsidian", hex: "08090B")
    }

    var body: some View {
        ZStack {
            AppBackground()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    cover

                    VStack(alignment: .leading, spacing: 8) {
                        Text(product.collection.uppercased())
                            .font(.system(size: 9, weight: .semibold))
                            .tracking(2.2)
                            .foregroundStyle(Color.emerald)
                        Text(product.name)
                            .font(.system(size: 30, weight: .heavy))
                            .tracking(-0.8)
                            .foregroundStyle(Color.softWhite)
                        Text(product.summary)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.mutedSilver)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 10) {
                            PriceLabel(price: product.price, size: 20)
                            Pill(text: "IN STOCK", icon: "checkmark")
                        }
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, Brand.screenPadding)

                    colorPicker

                    VStack(alignment: .leading, spacing: 12) {
                        Text("TECHNICAL")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(2)
                            .foregroundStyle(Color.mutedSilver)
                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: 10),
                                      GridItem(.flexible(), spacing: 10)],
                            spacing: 10
                        ) {
                            ForEach(product.specs) { spec in
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(spec.title.uppercased())
                                        .font(.system(size: 9, weight: .semibold))
                                        .tracking(1.1)
                                        .foregroundStyle(Color.mutedSilver)
                                    Text(spec.value)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Color.softWhite)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .glassPanel(cornerRadius: 16)
                            }
                        }
                    }
                    .padding(.horizontal, Brand.screenPadding)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("DETAILS")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(2)
                            .foregroundStyle(Color.mutedSilver)
                        Text(product.description)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.softWhite.opacity(0.78))
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, Brand.screenPadding)
                    .padding(.bottom, 24)
                }
                .padding(.top, 8)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                actionBar
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(34)
        .presentationBackground(Color.obsidian)
    }

    // MARK: Pieces

    private var cover: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Color.black.opacity(0.42))
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [selectedColor.color.opacity(0.38), .clear],
                            center: .center,
                            startRadius: 6,
                            endRadius: 190
                        )
                    )
                    .blur(radius: 14)
                Image(product.imageName)
                    .resizable()
                    .scaledToFit()
                    .padding(16)
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(selectedColor.color.opacity(0.14))
                    .blendMode(.softLight)
            }
            .frame(height: 318)
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
            )
            .animation(.easeInOut(duration: 0.3), value: colorID)

            IconButton(system: "xmark", identifier: "detail.close") {
                dismiss()
            }
            .padding(12)
        }
        .padding(.horizontal, Brand.screenPadding)
    }

    private var colorPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("COLOUR")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(Color.mutedSilver)
                Spacer()
                Text(selectedColor.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.softWhite.opacity(0.8))
                    .contentTransition(.opacity)
            }

            HStack(spacing: 12) {
                ForEach(product.colors) { option in
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) { colorID = option.id }
                        Haptics.selection()
                    } label: {
                        Circle()
                            .fill(option.color)
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle().strokeBorder(
                                    Color.softWhite.opacity(option.id == colorID ? 0.92 : 0.16),
                                    lineWidth: option.id == colorID ? 2 : 1
                                )
                            )
                            .padding(3)
                            .overlay(
                                Circle().strokeBorder(Color.emerald.opacity(option.id == colorID ? 0.6 : 0), lineWidth: 1)
                            )
                    }
                    .buttonStyle(PressableStyle(scale: 0.9))
                    .accessibilityLabel(option.name)
                }
                Spacer()
            }
        }
        .padding(14)
        .glassPanel(cornerRadius: 20)
        .padding(.horizontal, Brand.screenPadding)
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            FavoriteButton(isFavorite: store.isFavorite(product.id), size: 48) {
                store.toggleFavorite(product.id)
            }

            Button(action: addToCart) {
                HStack(spacing: 9) {
                    Image(systemName: added ? "checkmark" : "bag.badge.plus")
                        .font(.system(size: 14, weight: .bold))
                    Text(added ? "Added to Cart" : "Add to Cart")
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Text(product.price, format: .currency(code: "USD").precision(.fractionLength(0)))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                .foregroundStyle(Color.obsidian)
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Capsule().fill(Brand.emeraldGradient))
                .shadow(color: Color.emerald.opacity(0.3), radius: 16, y: 6)
            }
            .buttonStyle(PressableStyle())
            .accessibilityIdentifier("detail.addToCart")
        }
        .padding(.horizontal, Brand.screenPadding)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }

    private func addToCart() {
        store.addToCart(product, color: selectedColor)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { added = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeOut(duration: 0.25)) { added = false }
        }
    }
}
