import XCTest

final class PaginatedSearchTests: XCTestCase {
    @MainActor
    func testPageRetryAppendsUniqueRowsAndBackPreservesLoadedPages() {
        let app = launch("retry")
        search(in: app)
        let retry = app.buttons["search.page.retry"]

        reveal(retry, in: app)

        XCTAssertTrue(app.staticTexts["search.page.error"].exists)

        capture("Next-page failure retains rows")
        retry.tap()
        let last = app.buttons["repository.14"]

        reveal(last, in: app)

        XCTAssertFalse(app.staticTexts["search.page.error"].exists)
        XCTAssertLessThanOrEqual(app.buttons.matching(identifier: "repository.7").count, 1)

        let previousY = last.frame.minY

        last.tap()

        XCTAssertTrue(app.staticTexts["details.name"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["details.name"].label, "swift-page-14")

        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(last.waitForExistence(timeout: 5))
        XCTAssertTrue(last.isHittable)
        XCTAssertEqual(last.frame.minY, previousY, accuracy: 20)

        capture("Loaded pages after Back")
        top(in: app)

        XCTAssertEqual(app.textFields["search.query"].value as? String, "swift")
        XCTAssertTrue(app.staticTexts["search.incomplete"].exists)
    }

    @MainActor
    func testOptionsUseSubmittedKeywordAndSurviveDetailsWhileDraftIsPreserved() {
        let app = launch()
        search(in: app)
        let query = app.textFields["search.query"]

        query.tap()
        query.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        query.typeText("kotlin")
        chooseSort("Most stars", in: app)

        XCTAssertTrue(app.buttons["repository.14"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["search.results"].label, "Results for “swift”")
        XCTAssertEqual(query.value as? String, "kotlin")

        applyLanguage("Swift", in: app)

        let row = app.buttons["repository.13"]

        XCTAssertTrue(row.waitForExistence(timeout: 5))

        row.tap()

        XCTAssertTrue(app.staticTexts["details.name"].waitForExistence(timeout: 5))

        app.navigationBars.buttons.firstMatch.tap()
        top(in: app)

        XCTAssertEqual(query.value as? String, "kotlin")
        XCTAssertEqual(app.buttons["search.sort"].label, "Sort: Most stars")
        XCTAssertEqual(app.buttons["search.language"].label, "Language: Swift")
        XCTAssertEqual(app.staticTexts["search.results"].label, "Results for “swift”")

        app.buttons["search.submit"].tap()

        XCTAssertTrue(app.staticTexts["kotlin-page-13"].waitForExistence(timeout: 5))

        capture("Sorted and filtered search")
    }

    @MainActor
    func testLanguageValidationCancelAndClearingFilter() {
        let app = launch()
        search(in: app)

        app.buttons["search.language"].tap()
        let input = app.textFields["search.language.input"]

        XCTAssertTrue(input.waitForExistence(timeout: 5))

        input.tap()
        input.typeText("bad\"name")
        app.buttons["search.language.apply"].tap()

        XCTAssertTrue(app.staticTexts["search.language.validation"].waitForExistence(timeout: 5))

        capture("Language validation")
        app.buttons["search.language.cancel"].tap()

        XCTAssertEqual(app.buttons["search.language"].label, "Language: Any")

        applyLanguage("Common Lisp", in: app)
        XCTAssertTrue(app.staticTexts["search.empty"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["search.language"].label, "Language: Common Lisp")

        app.buttons["search.language"].tap()

        XCTAssertTrue(input.waitForExistence(timeout: 5))
        XCTAssertEqual(input.value as? String, "Common Lisp")
        // Tap beyond this short name so deletion starts at its end at every text size.
        input.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
        input.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 11))
        let clearedValue = input.value as? String

        XCTAssertTrue(clearedValue == "" || clearedValue == "Language name")

        app.buttons["search.language.apply"].tap()

        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["search.language"].label, "Language: Any")
    }

    @MainActor
    func testSelectingSortBeforeFirstSearchOnlyChangesTheSelection() {
        let app = launch()
        chooseSort("Recently updated", in: app)

        XCTAssertTrue(app.staticTexts["search.idle"].exists)
        XCTAssertFalse(app.staticTexts["search.results"].exists)

        search(in: app, firstID: 14)
        XCTAssertEqual(app.buttons["search.sort"].label, "Sort: Recently updated")
    }

    @MainActor
    func testPageRateLimitRetainsRowsAndDisablesRetry() {
        let app = launch("rate")
        search(in: app)
        let retry = app.buttons["search.page.retry"]

        reveal(retry, in: app)

        XCTAssertFalse(retry.isEnabled)
        XCTAssertFalse(app.staticTexts["search.error"].exists)

        capture("Next-page cooldown")
    }

    @MainActor
    func testSearchCapShowsAnExplanationAtTheEnd() {
        let app = launch("limit")
        search(in: app)

        reveal(app.staticTexts["search.page.limit"], in: app)

        XCTAssertFalse(app.buttons["search.page.retry"].exists)

        capture("Search result limit")
    }

    @MainActor
    private func launch(_ scenario: String = "normal") -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()

        app.launchArguments = [
            "--ui-test-search-pages=" + scenario, "--ui-test-search-sample",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        app.launch()

        XCTAssertTrue(app.textFields["search.query"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func search(in app: XCUIApplication, firstID: Int = 1) {
        let query = app.textFields["search.query"]

        query.tap()
        query.typeText("swift\n")

        XCTAssertTrue(app.buttons["repository.\(firstID)"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func chooseSort(_ title: String, in app: XCUIApplication) {
        app.buttons["search.sort"].tap()
        let item = app.buttons[title]

        XCTAssertTrue(item.waitForExistence(timeout: 5))

        item.tap()
    }

    @MainActor
    private func applyLanguage(_ language: String, in app: XCUIApplication) {
        app.buttons["search.language"].tap()
        let field = app.textFields["search.language.input"]

        XCTAssertTrue(field.waitForExistence(timeout: 5))

        field.tap()
        field.typeText(language)
        app.buttons["search.language.apply"].tap()
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<18 {
            if element.exists && element.isHittable { return }
            app.scrollViews["search.scroll"].swipeUp(velocity: .slow)
        }

        XCTAssertTrue(element.exists && element.isHittable)
    }

    @MainActor
    private func top(in app: XCUIApplication) {
        let query = app.textFields["search.query"]
        for _ in 0..<18 where !query.exists || !query.isHittable {
            app.scrollViews["search.scroll"].swipeDown(velocity: .slow)
        }
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
