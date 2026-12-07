import Foundation
import SwiftUI

// MARK: - Cart

struct CartLine: Identifiable, Codable, Hashable {
    let productID: String
    var colorID: String?
    var quantity: Int

    var id: String { productID }
}

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let icon: String
}

struct OrderReceipt: Identifiable, Equatable {
    let id = UUID()
    let number: String
    let total: Int
    let units: Int
}

// MARK: - Store

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var favorites: Set<String> = []
    @Published private(set) var cart: [CartLine] = []
    @Published var toast: ToastMessage?
    @Published private(set) var lastOrder: OrderReceipt?

    private enum Keys {
        static let favorites = "test.favorites.v1"
        static let cart = "test.cart.v1"
    }

    private let defaults: UserDefaults
    private var toastTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") {
            defaults.removeObject(forKey: Keys.favorites)
            defaults.removeObject(forKey: Keys.cart)
        }
        load()
    }

    // MARK: Lookup

    func product(id: String) -> Product? {
        Catalog.product(id: id)
    }

    func color(for line: CartLine) -> ProductColor? {
        guard let product = product(id: line.productID) else { return nil }
        return product.colors.first { $0.id == line.colorID } ?? product.colors.first
    }

    var favoriteProducts: [Product] {
        Catalog.products.filter { favorites.contains($0.id) }
    }

    func isFavorite(_ productID: String) -> Bool {
        favorites.contains(productID)
    }

    var cartCount: Int {
        cart.reduce(0) { $0 + $1.quantity }
    }

    var cartTotal: Int {
        cart.reduce(0) { total, line in
            total + (product(id: line.productID)?.price ?? 0) * line.quantity
        }
    }

    var isCartEmpty: Bool { cart.isEmpty }

    // MARK: Favorites

    func toggleFavorite(_ productID: String) {
        if favorites.contains(productID) {
            favorites.remove(productID)
            showToast("Removed from favorites", icon: "heart.slash.fill")
        } else {
            favorites.insert(productID)
            showToast("Added to favorites", icon: "heart.fill")
        }
        persistFavorites()
        Haptics.impact(.light)
    }

    // MARK: Cart

    func addToCart(_ product: Product, color: ProductColor? = nil) {
        let chosen = color ?? product.colors.first
        if let index = cart.firstIndex(where: { $0.productID == product.id }) {
            cart[index].quantity += 1
            cart[index].colorID = chosen?.id ?? cart[index].colorID
        } else {
            cart.append(CartLine(productID: product.id, colorID: chosen?.id, quantity: 1))
        }
        persistCart()
        Haptics.success()
        showToast("\(product.name) added to cart", icon: "bag.fill")
    }

    func increment(_ productID: String) {
        guard let index = cart.firstIndex(where: { $0.productID == productID }) else { return }
        cart[index].quantity += 1
        persistCart()
        Haptics.impact(.light)
    }

    func decrement(_ productID: String) {
        guard let index = cart.firstIndex(where: { $0.productID == productID }) else { return }
        if cart[index].quantity > 1 {
            cart[index].quantity -= 1
        } else {
            cart.remove(at: index)
        }
        persistCart()
        Haptics.impact(.light)
    }

    func removeFromCart(_ productID: String) {
        cart.removeAll { $0.productID == productID }
        persistCart()
        Haptics.impact(.medium)
    }

    func clearCart() {
        cart.removeAll()
        persistCart()
    }

    @discardableResult
    func checkout() -> OrderReceipt? {
        guard !cart.isEmpty else { return nil }
        let total = cartTotal
        let units = cartCount
        let number = String(format: "TX-%04d", Int.random(in: 1000...9999))
        let receipt = OrderReceipt(number: number, total: total, units: units)
        lastOrder = receipt
        clearCart()
        Haptics.success()
        return receipt
    }

    // MARK: Toast

    func showToast(_ text: String, icon: String = "checkmark.circle.fill") {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            toast = ToastMessage(text: text, icon: icon)
        }
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            guard let self, !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) { self.toast = nil }
        }
    }

    // MARK: Persistence

    private func persistFavorites() {
        defaults.set(Array(favorites).sorted(), forKey: Keys.favorites)
    }

    private func persistCart() {
        if let data = try? JSONEncoder().encode(cart) {
            defaults.set(data, forKey: Keys.cart)
        }
    }

    private func load() {
        if let stored = defaults.stringArray(forKey: Keys.favorites) {
            favorites = Set(stored)
        }
        if let data = defaults.data(forKey: Keys.cart),
           let decoded = try? JSONDecoder().decode([CartLine].self, from: data) {
            cart = decoded.filter { Catalog.product(id: $0.productID) != nil && $0.quantity > 0 }
        }
    }
}
