import XCTest

final class SettingsFlowTests: XCTestCase {
    @MainActor
    func testSettingsPreserveSearchAndPersistAcrossRestart() async {
        let store = "--ui-test-settings-store=" + UUID().uuidString
        let app = launch(extra: [store])

        let query = app.textFields["search.query"]
        query.tap()
        query.typeText("swift\n")

        let lastVisibleRow = app.buttons["repository.14"]
        for _ in 0..<30 where !lastVisibleRow.exists || !lastVisibleRow.isHittable {
            app.scrollViews["search.scroll"].swipeUp(velocity: .slow)
        }
        XCTAssertTrue(lastVisibleRow.isHittable)
        let rowY = lastVisibleRow.frame.minY

        openSettings(in: app)
        await waitForSelection("system", in: app)
        app.buttons["settings.theme.dark"].tap()
        await waitForSelection("dark", in: app)

        app.navigationBars["Settings"].buttons.firstMatch.tap()
        XCTAssertTrue(lastVisibleRow.isHittable)
        XCTAssertEqual(lastVisibleRow.frame.minY, rowY, accuracy: 20)

        app.tabBars.buttons["Favorites"].tap()
        openSettings(in: app)
        await waitForSelection("dark", in: app)
        app.buttons["settings.theme.light"].tap()
        await waitForSelection("light", in: app)
        app.navigationBars["Settings"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Favorites"].exists)

        app.terminate()
        app.launch()
        openSettings(in: app)
        await waitForSelection("light", in: app)
    }

    @MainActor
    func testReadFailureAndSaveFailureCanRecover() async {
        let app = launch(extra: [
            "--ui-test-settings=readFailure", "--ui-test-settings=writeFailure",
        ])
        openSettings(in: app)

        XCTAssertTrue(app.staticTexts["settings.readError"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["settings.theme.dark"].exists)
        app.buttons["settings.retryRead"].tap()
        await waitForSelection("system", in: app)

        app.buttons["settings.theme.dark"].tap()
        XCTAssertTrue(app.staticTexts["settings.saveError"].waitForExistence(timeout: 5))
        await waitForSelection("system", in: app)

        app.buttons["settings.retrySave"].tap()
        await waitForSelection("dark", in: app)
        XCTAssertFalse(app.staticTexts["settings.saveError"].exists)
    }

    @MainActor
    private func launch(extra: [String]) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()

        app.launchArguments =
            [
                "--ui-test-search-sample", "--ui-test-details=many",
                "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            ] + extra
        app.launch()
        return app
    }

    @MainActor
    private func openSettings(in app: XCUIApplication) {
        let gear = app.buttons["settings.open"]
        XCTAssertTrue(gear.waitForExistence(timeout: 5))
        XCTAssertEqual(gear.label, "Settings")
        gear.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func waitForSelection(_ theme: String, in app: XCUIApplication) async {
        let button = app.buttons["settings.theme.\(theme)"]
        let selected = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in button.exists && button.isSelected },
            object: nil
        )
        await fulfillment(of: [selected], timeout: 5)
    }
}
