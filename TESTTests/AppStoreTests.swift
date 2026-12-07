import XCTest
@testable import TEST

final class AppStoreTests: XCTestCase {
    private let suiteName = "com.testlab.test.tests"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
    }

    // MARK: Catalog

    @MainActor
    func testCatalogIsComplete() {
        XCTAssertEqual(Catalog.products.count, 6)
        XCTAssertEqual(Set(Catalog.products.map(\.id)).count, 6)

        for product in Catalog.products {
            XCTAssertFalse(product.name.isEmpty)
            XCTAssertGreaterThan(product.price, 0)
            XCTAssertFalse(product.colors.isEmpty)
            XCTAssertEqual(product.specs.count, 4)
            XCTAssertNotNil(Catalog.product(id: product.id))
        }
    }

    @MainActor
    func testProductLookupHandlesUnknownIdentifiers() {
        XCTAssertNil(Catalog.product(id: "does-not-exist"))
    }

    // MARK: Cart

    @MainActor
    func testAddToCartAccumulatesQuantity() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[0]

        store.addToCart(product)
        store.addToCart(product)

        XCTAssertEqual(store.cartCount, 2)
        XCTAssertEqual(store.cart.count, 1)
        XCTAssertEqual(store.cartTotal, product.price * 2)
    }

    @MainActor
    func testDecrementRemovesLineAtOne() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[1]

        store.addToCart(product)
        store.decrement(product.id)

        XCTAssertTrue(store.isCartEmpty)
        XCTAssertEqual(store.cartTotal, 0)
    }

    @MainActor
    func testRemoveFromCart() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[2]

        store.addToCart(product)
        store.addToCart(product)
        store.removeFromCart(product.id)

        XCTAssertTrue(store.isCartEmpty)
    }

    @MainActor
    func testCheckoutClearsCartAndReturnsReceipt() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[3]

        store.addToCart(product)
        store.addToCart(product)
        let expected = product.price * 2

        let receipt = store.checkout()

        XCTAssertNotNil(receipt)
        XCTAssertEqual(receipt?.total, expected)
        XCTAssertEqual(receipt?.units, 2)
        XCTAssertTrue(store.isCartEmpty)
    }

    @MainActor
    func testCheckoutWithEmptyCartReturnsNil() {
        let store = AppStore(defaults: defaults)
        XCTAssertNil(store.checkout())
    }

    // MARK: Favorites

    @MainActor
    func testToggleFavorite() {
        let store = AppStore(defaults: defaults)
        let id = Catalog.products[4].id

        XCTAssertFalse(store.isFavorite(id))
        store.toggleFavorite(id)
        XCTAssertTrue(store.isFavorite(id))
        XCTAssertEqual(store.favoriteProducts.map(\.id), [id])
        store.toggleFavorite(id)
        XCTAssertFalse(store.isFavorite(id))
    }

    // MARK: Persistence

    @MainActor
    func testFavoritesPersistAcrossInstances() {
        let id = Catalog.products[5].id
        do {
            let store = AppStore(defaults: defaults)
            store.toggleFavorite(id)
        }
        let restored = AppStore(defaults: defaults)
        XCTAssertTrue(restored.isFavorite(id))
    }

    @MainActor
    func testCartPersistsAcrossInstances() {
        let product = Catalog.products[0]
        do {
            let store = AppStore(defaults: defaults)
            store.addToCart(product)
            store.addToCart(product)
        }
        let restored = AppStore(defaults: defaults)
        XCTAssertEqual(restored.cartCount, 2)
        XCTAssertEqual(restored.cart.first?.productID, product.id)
        XCTAssertEqual(restored.cartTotal, product.price * 2)
    }

    @MainActor
    func testSelectedColorIsStoredOnCartLine() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[0]
        let color = product.colors[2]

        store.addToCart(product, color: color)

        XCTAssertEqual(store.cart.first?.colorID, color.id)
    }
}
