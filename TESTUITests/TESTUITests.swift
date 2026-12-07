import XCTest

final class TESTUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestReset"]
        app.launch()
        XCTAssertTrue(app.buttons["nav.home"].waitForExistence(timeout: 20))
        // Wait for the branded launch overlay to fade out.
        Thread.sleep(forTimeInterval: 2.0)
        return app
    }

    func testBootAndNavigation() {
        let app = launch()

        XCTAssertTrue(app.buttons["nav.explore"].exists)
        XCTAssertTrue(app.buttons["nav.favorites"].exists)
        XCTAssertTrue(app.buttons["nav.cart"].exists)
        XCTAssertTrue(app.staticTexts["Experience the\nFuture."].exists
            || app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Experience")).firstMatch.exists)
    }

    func testOpenProductAndAddToCart() {
        let app = launch()

        let card = app.buttons["product-obsidian-x1"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()

        let add = app.buttons["detail.addToCart"]
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        add.tap()

        let close = app.buttons["detail.close"]
        XCTAssertTrue(close.exists)
        close.tap()

        let cart = app.buttons["header.cart"]
        XCTAssertTrue(cart.waitForExistence(timeout: 8))
        cart.tap()

        XCTAssertTrue(app.staticTexts["OBSIDIAN X1"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["cart.checkout"].exists)
    }

    func testFavoriteCollection() {
        let app = launch()

        let card = app.buttons["product-phantom"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        card.tap()

        let close = app.buttons["detail.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 8))
        close.tap()

        let favorites = app.buttons["header.favorites"]
        XCTAssertTrue(favorites.waitForExistence(timeout: 8))
        favorites.tap()

        XCTAssertTrue(app.staticTexts["Favorites"].waitForExistence(timeout: 8))
    }
}
