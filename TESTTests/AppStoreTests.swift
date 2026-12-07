import XCTest
@testable import TEST

@MainActor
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

    func testProductLookupHandlesUnknownIdentifiers() {
        XCTAssertNil(Catalog.product(id: "does-not-exist"))
    }

    // MARK: Cart

    func testAddToCartAccumulatesQuantity() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[0]

        store.addToCart(product)
        store.addToCart(product)

        XCTAssertEqual(store.cartCount, 2)
        XCTAssertEqual(store.cart.count, 1)
        XCTAssertEqual(store.cartTotal, product.price * 2)
    }

    func testDecrementRemovesLineAtOne() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[1]

        store.addToCart(product)
        store.decrement(product.id)

        XCTAssertTrue(store.isCartEmpty)
        XCTAssertEqual(store.cartTotal, 0)
    }

    func testRemoveFromCart() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[2]

        store.addToCart(product)
        store.addToCart(product)
        store.removeFromCart(product.id)

        XCTAssertTrue(store.isCartEmpty)
    }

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

    func testCheckoutWithEmptyCartReturnsNil() {
        let store = AppStore(defaults: defaults)
        XCTAssertNil(store.checkout())
    }

    // MARK: Favorites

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

    func testFavoritesPersistAcrossInstances() {
        let id = Catalog.products[5].id
        do {
            let store = AppStore(defaults: defaults)
            store.toggleFavorite(id)
        }
        let restored = AppStore(defaults: defaults)
        XCTAssertTrue(restored.isFavorite(id))
    }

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

    func testSelectedColorIsStoredOnCartLine() {
        let store = AppStore(defaults: defaults)
        let product = Catalog.products[0]
        let color = product.colors[2]

        store.addToCart(product, color: color)

        XCTAssertEqual(store.cart.first?.colorID, color.id)
    }
}
