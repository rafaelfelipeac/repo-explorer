import XCTest

final class FavoritesFlowTests: XCTestCase {
    @MainActor
    func testSearchFavoritesAndDetailsShareCommittedStars() {
        let app = launch()
        tab("Favorites", in: app)

        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        tab("Search", in: app)
        search(in: app)
        let star = app.buttons["favorite.1"]
        wait(star, value: "Not saved")
        star.tap()
        wait(star, value: "Saved")

        XCTAssertFalse(app.staticTexts["details.name"].exists)

        tab("Favorites", in: app)
        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 5))
        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.name"].waitForExistence(timeout: 5))
        wait(app.buttons["favorite.1"], value: "Saved")
        app.buttons["favorite.1"].tap()
        wait(app.buttons["favorite.1"], value: "Not saved")
        capture("Favorite removed in Details")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        tab("Search", in: app)
        wait(app.buttons["favorite.1"], value: "Not saved")
        XCTAssertEqual(app.textFields["search.query"].value as? String, "swift")
    }

    @MainActor
    func testReadFailureDisablesStarsAndRetryRestoresFavorites() {
        let app = launch(extra: ["--ui-test-favorites=readFailure"])
        search(in: app)

        XCTAssertFalse(app.buttons["favorite.1"].isEnabled)
        XCTAssertEqual(app.buttons["favorite.1"].value as? String, "Unavailable")

        tab("Favorites", in: app)
        XCTAssertTrue(app.staticTexts["favorites.error"].waitForExistence(timeout: 5))
        capture("Favorites read failure")
        app.buttons["favorites.retry"].tap()

        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        tab("Search", in: app)
        wait(app.buttons["favorite.1"], value: "Not saved")
        XCTAssertTrue(app.buttons["favorite.1"].isEnabled)
    }

    @MainActor
    func testFailedWritesPreserveStarsAndRowsUntilRetrySucceeds() {
        let app = launch(extra: ["--ui-test-favorites=writeFailure"])
        search(in: app)
        wait(app.buttons["favorite.1"], value: "Not saved")
        app.buttons["favorite.1"].tap()

        XCTAssertTrue(app.staticTexts["favorite.error"].waitForExistence(timeout: 5))
        wait(app.buttons["favorite.1"], value: "Not saved")
        app.buttons["favorite.1"].tap()
        wait(app.buttons["favorite.1"], value: "Saved")

        tab("Favorites", in: app)
        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 5))
        app.buttons["favorite.1"].tap()

        XCTAssertTrue(app.staticTexts["favorite.error"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["repository.1"].exists)
        wait(app.buttons["favorite.1"], value: "Saved")
        capture("Failed removal preserves favorite")
        app.buttons["favorite.1"].tap()

        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testPendingSaveContinuesAcrossNavigationAndTabChanges() {
        let app = launch(extra: ["--ui-test-favorites=slowWrite"])
        search(in: app)
        wait(app.buttons["favorite.1"], value: "Not saved")
        app.buttons["favorite.1"].tap()

        XCTAssertFalse(app.buttons["favorite.1"].isEnabled)

        app.buttons["repository.1"].tap()
        XCTAssertTrue(app.staticTexts["details.name"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["favorite.1"].isEnabled)

        tab("Favorites", in: app)
        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 12))
        wait(app.buttons["favorite.1"], value: "Saved")

        tab("Search", in: app)
        XCTAssertTrue(app.staticTexts["details.name"].exists)
        wait(app.buttons["favorite.1"], value: "Saved")
    }

    @MainActor
    func testPersistedFavoritesProvideOfflineDetailsAndRemovalSurvivesRestart() {
        let store = "--ui-test-favorites-store=" + UUID().uuidString
        let app = launch(extra: [store, "--ui-test-favorites-reset"])
        search(in: app)
        wait(app.buttons["favorite.1"], value: "Not saved")
        app.buttons["favorite.1"].tap()
        wait(app.buttons["favorite.1"], value: "Saved")
        app.terminate()
        app.launchArguments.removeAll { $0 == "--ui-test-favorites-reset" }
        app.launchArguments.append("--ui-test-details=offline")
        app.launch()
        tab("Favorites", in: app)

        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 10))

        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.offline"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["details.name"].label, "swift-notes")
        XCTAssertTrue(app.buttons["details.offline.retry"].exists)
        capture("Saved Details after offline restart")

        app.buttons["favorite.1"].tap()
        wait(app.buttons["favorite.1"], value: "Not saved")

        XCTAssertTrue(app.staticTexts["details.offline"].exists)
        XCTAssertTrue(app.staticTexts["details.name"].exists)

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        tab("Favorites", in: app)

        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testTabsKeepIndependentDetailsAndTheEditedSearchDraft() {
        let app = launch(extra: ["--ui-test-details=retry"])
        search(in: app)
        let query = app.textFields["search.query"]
        query.tap()
        query.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        query.typeText("kotlin")
        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.buttons["details.retry"].waitForExistence(timeout: 5))

        app.buttons["details.retry"].tap()

        XCTAssertTrue(app.staticTexts["Details load 2"].waitForExistence(timeout: 5))

        tab("Favorites", in: app)
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        tab("Search", in: app)
        XCTAssertTrue(app.staticTexts["Details load 2"].exists)

        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertEqual(query.value as? String, "kotlin")
        XCTAssertEqual(app.staticTexts["search.results"].label, "Results for “swift”")
    }

    @MainActor
    func testHiddenDetailsCancelsLoadingAndRestartsOnReturn() {
        let app = launch(extra: ["--ui-test-details=resume"])
        search(in: app)
        app.buttons["repository.1"].tap()

        XCTAssertTrue(app.staticTexts["details.loading"].waitForExistence(timeout: 5))

        tab("Favorites", in: app)
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        tab("Search", in: app)
        XCTAssertTrue(app.staticTexts["Details load 2"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testLoadedSearchPagesAndPositionSurviveTabChanges() {
        let app = launch(extra: ["--ui-test-search-pages=normal"])
        search(in: app)
        let row = app.buttons["repository.14"]

        for _ in 0..<30 where !row.exists || !row.isHittable {
            app.scrollViews["search.scroll"].swipeUp(velocity: .slow)
        }

        XCTAssertTrue(row.isHittable)
        let previousY = row.frame.minY

        tab("Favorites", in: app)
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        tab("Search", in: app)
        XCTAssertTrue(row.isHittable)
        XCTAssertEqual(row.frame.minY, previousY, accuracy: 20)
        capture("Loaded pages after tab switch")
    }

    @MainActor
    func testSwitchingTabsDoesNotCancelOrRestartSubmittedSearch() {
        let app = launch(extra: ["--ui-test-search-delayed"])
        let query = app.textFields["search.query"]
        query.tap()
        query.typeText("swift\n")

        XCTAssertTrue(app.staticTexts["search.loading"].waitForExistence(timeout: 5))

        tab("Favorites", in: app)
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))

        tab("Search", in: app)
        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 12))
        XCTAssertFalse(app.staticTexts["search.idle"].exists)
        XCTAssertEqual(query.value as? String, "swift")
    }

    @MainActor
    private func launch(extra: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments =
            [
                "--ui-test-search-sample", "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            ] + extra
        app.launch()

        XCTAssertTrue(app.textFields["search.query"].waitForExistence(timeout: 5))

        return app
    }

    @MainActor
    private func search(in app: XCUIApplication) {
        let field = app.textFields["search.query"]
        field.tap()
        field.typeText("swift\n")

        XCTAssertTrue(app.buttons["repository.1"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func tab(_ title: String, in app: XCUIApplication) {
        app.tabBars.buttons[title].tap()
    }

    @MainActor
    private func wait(_ element: XCUIElement, value: String) {
        let predicate = NSPredicate(format: "exists == true AND value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)

        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 10), .completed)
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
