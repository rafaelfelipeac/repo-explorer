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
    func testIncompleteResultsAreLabeledEvenWithNoItems() {
        let app = launch(arguments: ["--ui-test-search-incomplete"])
        let query = app.textFields["search.query"]

        query.tap()
        query.typeText("swift\n")

        XCTAssertTrue(app.staticTexts["swift-notes"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["search.incomplete"].exists)

        query.tap()
        query.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        query.typeText("no-matching-repositories\n")

        XCTAssertTrue(app.staticTexts["search.empty"].waitForExistence(timeout: 5))
        XCTAssertEqual(
            app.staticTexts["search.empty"].label,
            "No repositories returned for “no-matching-repositories”.")
        XCTAssertTrue(app.staticTexts["search.incomplete"].exists)

        capture("Incomplete empty search", in: app)
    }

    @MainActor
    func testRateLimitDisablesSearchAndRetryWhileAllowingDraftEdits() {
        let app = launch(arguments: ["--ui-test-search-rate-limit"])
        let query = app.textFields["search.query"]

        query.tap()
        query.typeText("swift\n")

        XCTAssertTrue(app.staticTexts["search.error"].waitForExistence(timeout: 5))
        XCTAssertEqual(query.value as? String, "swift")
        XCTAssertFalse(app.buttons["search.retry"].isEnabled)
        XCTAssertFalse(app.buttons["search.submit"].isEnabled)

        query.tap()
        query.typeText("ui")

        XCTAssertEqual(query.value as? String, "swiftui")
        XCTAssertFalse(app.buttons["search.submit"].isEnabled)

        capture("Search rate limit", in: app)
    }

    @MainActor
    func testRateLimitDeadlineReenablesControlsAndRetryCanRecover() async {
        let app = launch(arguments: ["--ui-test-search-rate-limit-expiry"])
        let query = app.textFields["search.query"]

        query.tap()
        query.typeText("swift\n")

        XCTAssertTrue(app.staticTexts["search.error"].waitForExistence(timeout: 5))
        XCTAssertEqual(query.value as? String, "swift")

        let retry = app.buttons["search.retry"]

        XCTAssertFalse(retry.isEnabled)

        let enabled = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == true"), object: retry
        )
        await fulfillment(of: [enabled], timeout: 15)

        XCTAssertTrue(app.buttons["search.submit"].isEnabled)

        retry.tap()

        XCTAssertTrue(app.staticTexts["swift-notes"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["search.error"].exists)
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

        app.launchArguments =
            arguments + [
                "--ui-test-search-sample", "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            ]
        app.launch()

        XCTAssertTrue(app.textFields["search.query"].waitForExistence(timeout: 5))
        return app
    }
}
