import SwiftUI

// MARK: - Sheet chrome

struct SheetHeader: View {
    let title: String
    var subtitle: String? = nil
    var onClose: () -> Void

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 24, weight: .heavy))
                    .tracking(-0.4)
                    .foregroundStyle(Color.softWhite)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .tracking(0.6)
                        .foregroundStyle(Color.mutedSilver)
                }
            }
            Spacer()
            IconButton(system: "xmark", identifier: "sheet.close", action: onClose)
        }
        .padding(.horizontal, Brand.screenPadding)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Color.emerald.opacity(0.8))
                .padding(.bottom, 2)
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.softWhite)
            Text(message)
                .font(.system(size: 13))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.mutedSilver)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(30)
    }
}

// MARK: - Cart

struct CartSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var receipt: OrderReceipt?

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 0) {
                SheetHeader(
                    title: "Cart",
                    subtitle: store.isCartEmpty ? "Nothing selected yet" : "\(store.cartCount) item\(store.cartCount == 1 ? "" : "s")",
                    onClose: { dismiss() }
                )

                if store.isCartEmpty {
                    EmptyStateView(
                        icon: "bag",
                        title: "Your cart is empty",
                        message: "Open any object from the collection and add it to the cart."
                    )
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(store.cart) { line in
                                row(for: line)
                            }
                        }
                        .padding(.horizontal, Brand.screenPadding)
                        .padding(.bottom, 16)
                    }

                    footer
                }
            }

            if let receipt {
                ReceiptOverlay(receipt: receipt) {
                    withAnimation(.easeOut(duration: 0.25)) { self.receipt = nil }
                    dismiss()
                }
                .transition(.opacity)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(34)
        .presentationBackground(Color.obsidian)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: receipt)
    }

    private func row(for line: CartLine) -> some View {
        let product = store.product(id: line.productID)

        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.black.opacity(0.4))
                if let product {
                    Image(product.imageName)
                        .resizable()
                        .scaledToFit()
                        .padding(4)
                }
            }
            .frame(width: 62, height: 62)

            VStack(alignment: .leading, spacing: 4) {
                Text(product?.name ?? "Unknown")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.softWhite)
                    .lineLimit(1)
                Text(store.color(for: line)?.name ?? "")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.mutedSilver)
                PriceLabel(price: (product?.price ?? 0) * line.quantity, size: 12)
            }

            Spacer(minLength: 6)

            HStack(spacing: 8) {
                stepper(icon: "minus", identifier: "cart.minus") {
                    store.decrement(line.productID)
                }
                Text("\(line.quantity)")
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.softWhite)
                    .frame(minWidth: 16)
                    .contentTransition(.numericText())
                stepper(icon: "plus", identifier: "cart.plus") {
                    store.increment(line.productID)
                }
            }
        }
        .padding(10)
        .glassPanel(cornerRadius: 20)
    }

    private func stepper(icon: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Color.softWhite)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.white.opacity(0.08)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8))
        }
        .buttonStyle(PressableStyle(scale: 0.85))
        .accessibilityIdentifier(identifier)
    }

    private var footer: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Total")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.mutedSilver)
                Spacer()
                PriceLabel(price: store.cartTotal, size: 24)
            }

            PrimaryButton(
                title: "Checkout",
                systemImage: "lock.fill",
                identifier: "cart.checkout"
            ) {
                receipt = store.checkout()
            }

            Text("Demonstration checkout — no payment is processed.")
                .font(.system(size: 10))
                .foregroundStyle(Color.mutedSilver.opacity(0.8))
        }
        .padding(.horizontal, Brand.screenPadding)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Favorites

struct FavoritesSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 0) {
                SheetHeader(
                    title: "Favorites",
                    subtitle: store.favoriteProducts.isEmpty
                        ? "Saved objects appear here"
                        : "\(store.favoriteProducts.count) saved",
                    onClose: { dismiss() }
                )

                if store.favoriteProducts.isEmpty {
                    EmptyStateView(
                        icon: "heart",
                        title: "No favorites yet",
                        message: "Tap the heart on any object to keep it here. Favorites are stored on this device."
                    )
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(store.favoriteProducts) { product in
                                favoriteCard(product)
                            }
                        }
                        .padding(.horizontal, Brand.screenPadding)
                        .padding(.bottom, 24)
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(34)
        .presentationBackground(Color.obsidian)
    }

    private func favoriteCard(_ product: Product) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.black.opacity(0.4))
                    Image(product.imageName)
                        .resizable()
                        .scaledToFit()
                        .padding(6)
                }
                .frame(height: 118)

                FavoriteButton(isFavorite: true, size: 28) {
                    store.toggleFavorite(product.id)
                }
                .accessibilityIdentifier("favorite-sheet-\(product.id)")
                .padding(7)
            }

            Text(product.name)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.softWhite)
                .lineLimit(1)
            HStack {
                PriceLabel(price: product.price, size: 12)
                Spacer()
                Button {
                    store.addToCart(product)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.obsidian)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.emerald))
                }
                .buttonStyle(PressableStyle(scale: 0.85))
                .accessibilityLabel("Add \(product.name) to cart")
            }
        }
        .padding(10)
        .glassPanel(cornerRadius: 20)
    }
}

// MARK: - Receipt

struct ReceiptOverlay: View {
    let receipt: OrderReceipt
    var onDone: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.emerald.opacity(0.14))
                        .frame(width: 92, height: 92)
                    Circle()
                        .strokeBorder(Color.emerald.opacity(0.5), lineWidth: 1)
                        .frame(width: 92, height: 92)
                    Image(systemName: "checkmark")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Color.emerald)
                }

                Text("Order placed")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(Color.softWhite)

                Text("Order \(receipt.number) · \(receipt.units) unit\(receipt.units == 1 ? "" : "s")")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mutedSilver)

                PriceLabel(price: receipt.total, size: 26)
                    .padding(.top, 2)

                Text("This is a demonstration. No payment was taken and nothing will ship.")
                    .font(.system(size: 11))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.mutedSilver.opacity(0.85))
                    .padding(.horizontal, 12)

                PrimaryButton(title: "Done", systemImage: "checkmark", identifier: "receipt.done", action: onDone)
                    .padding(.top, 4)
            }
            .padding(26)
            .frame(maxWidth: 320)
            .glassPanel(cornerRadius: 30)
            .padding(.horizontal, 30)
        }
    }
}
