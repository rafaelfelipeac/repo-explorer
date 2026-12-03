import XCTest

final class DetailsFlowTests: XCTestCase {
    @MainActor
    func testDetailsRetriesTheSameIDAndReopeningLoadsAgain() {
        let app = launch(scenario: "retry")
        search("swift", in: app)

        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.error"].waitForExistence(timeout: 5))

        app.buttons["details.retry"].tap()

        XCTAssertTrue(app.staticTexts["details.name"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["details.name"].label, "swift-notes")
        XCTAssertTrue(app.staticTexts["Details load 2"].exists)
        XCTAssertEqual(app.staticTexts["details.forks"].label, "Forks: 7")
        XCTAssertTrue(app.staticTexts["details.updated"].exists)
        XCTAssertEqual(
            app.staticTexts["details.url"].label, "https://github.com/sample-dev/swift-notes")

        capture("Repository details", in: app)
        back(in: app)
        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["Details load 3"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testNotFoundOffersNativeBackWithoutRetry() {
        let app = launch(scenario: "notFound")
        search("swift", in: app)

        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.notFound"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["details.retry"].exists)
        back(in: app)
        XCTAssertTrue(app.buttons["repository.1"].exists)
    }

    @MainActor
    func testBackWhileLoadingPreservesEditedDraftAndResults() {
        let app = launch(scenario: "slow")
        search("swift", in: app)
        let query = app.textFields["search.query"]

        query.tap()
        query.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        query.typeText("kotlin")
        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.loading"].waitForExistence(timeout: 5))
        back(in: app)
        XCTAssertEqual(app.textFields["search.query"].value as? String, "kotlin")
        XCTAssertTrue(app.buttons["repository.1"].exists)
        XCTAssertFalse(app.staticTexts["search.error"].exists)
    }

    @MainActor
    func testUnusableLinkLeavesMetadataAvailable() {
        let app = launch(scenario: "invalidURL")
        search("swift", in: app)

        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.linkUnavailable"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["details.name"].exists)
        XCTAssertFalse(app.buttons["details.openGitHub"].exists)
    }

    @MainActor
    func testRejectedExternalOpenShowsFeedbackWithoutLeavingTheApp() {
        let app = launch(scenario: "openURLFailure")
        search("swift", in: app)

        app.buttons["repository.1"].tap()
        let open = app.buttons["details.openGitHub"]

        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        XCTAssertTrue(app.staticTexts["details.openFailed"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.state, .runningForeground)

        capture("GitHub link failure", in: app)
    }

    @MainActor
    func testDetailsRateLimitDisablesRetry() {
        let app = launch(scenario: "rateLimit")
        search("swift", in: app)

        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.error"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["details.retry"].isEnabled)
    }

    @MainActor
    func testBackRestoresScrollPositionDraftAndResultsWithoutSearchingAgain() {
        let app = launch(scenario: "many")
        search("swift", in: app)
        let query = app.textFields["search.query"]
        let row = app.buttons["repository.20"]
        for _ in 0..<30 where !row.exists || !row.isHittable {
            app.scrollViews["search.scroll"].swipeUp(velocity: .slow)
        }

        capture("Scrolled search before opening Details", in: app)

        XCTAssertTrue(row.isHittable)

        let previousY = row.frame.minY

        row.tap()

        XCTAssertTrue(app.staticTexts["details.name"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["details.name"].label, "swift-example-20")
        back(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.isHittable)
        XCTAssertEqual(row.frame.minY, previousY, accuracy: 20)

        capture("Search position after Back", in: app)
        for _ in 0..<30 where !query.exists || !query.isHittable {
            app.scrollViews["search.scroll"].swipeDown(velocity: .slow)
        }

        XCTAssertEqual(query.value as? String, "swift")
        XCTAssertEqual(app.staticTexts["search.results"].label, "Results for “swift”")
    }

    @MainActor
    private func launch(scenario: String) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()

        app.launchArguments = [
            "--ui-test-search-sample", "--ui-test-details=" + scenario,
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        app.launch()

        XCTAssertTrue(app.textFields["search.query"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func search(_ keyword: String, in app: XCUIApplication) {
        let query = app.textFields["search.query"]

        query.tap()
        query.typeText(keyword + "\n")

        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func back(in app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(app.staticTexts["search.title"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func capture(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
