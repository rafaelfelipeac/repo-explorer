import XCTest

final class SearchFlowTests: XCTestCase {
    @MainActor
    func testBlankValidationClearsWhenEditingAndButtonSubmits() {
        let app = launch()
        app.buttons["search.submit"].tap()
        XCTAssertTrue(app.staticTexts["search.validation"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["search.idle"].exists)
        capture("Search validation", in: app)
        let query = app.textFields["search.query"]
        query.tap()
        query.typeText("swift")
        XCTAssertFalse(app.staticTexts["search.validation"].exists)
        app.buttons["search.submit"].tap()
        XCTAssertTrue(app.staticTexts["swift-notes"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["search.results"].label, "Results for “swift”")
    }

    @MainActor
    func testUnmatchedQueryDisplaysAnEmptyState() {
        let app = launch()
        let query = app.textFields["search.query"]
        query.tap()
        query.typeText("no-matching-repositories\n")
        XCTAssertTrue(app.staticTexts["search.empty"].waitForExistence(timeout: 5))
        XCTAssertEqual(
            app.staticTexts["search.empty"].label,
            "No repositories found for “no-matching-repositories”."
        )
        XCTAssertFalse(app.staticTexts["search.results"].exists)
    }

    @MainActor
    func testRetryUsesTheFailedQueryWhenTheDraftChanges() {
        let app = launch(arguments: ["--ui-test-search-retry"])
        let query = app.textFields["search.query"]
        query.tap()
        query.typeText("swift\n")
        XCTAssertTrue(app.staticTexts["search.error"].waitForExistence(timeout: 5))
        capture("Search failure", in: app)
        query.tap()
        query.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        query.typeText("kotlin")
        app.buttons["search.retry"].tap()
        XCTAssertTrue(app.staticTexts["swift-notes"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["search.results"].label, "Results for “swift”")
        XCTAssertEqual(query.value as? String, "kotlin")
    }

    @MainActor
    func testOptionalMetadataIsOmitted() {
        let app = launch()
        let query = app.textFields["search.query"]
        query.tap()
        query.typeText("minimal\n")
        XCTAssertTrue(app.staticTexts["minimal-repository"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Owner: example"].exists)
        XCTAssertTrue(app.staticTexts["Stars: 0"].exists)
        XCTAssertEqual(
            app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Language:")).count,
            0
        )
    }

    @MainActor
    private func capture(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func launch(arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = arguments + ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.textFields["search.query"].waitForExistence(timeout: 5))
        return app
    }
}
