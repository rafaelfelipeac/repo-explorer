import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testSearchSurvivesRotation() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = XCUIApplication()

        app.launchArguments = [
            "--ui-test-search-sample", "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        app.launch()

        let title = app.navigationBars["Search"].staticTexts["Search"]

        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Search")
        XCTAssertFalse(app.staticTexts["search.sampleData"].exists)

        let query = app.textFields["search.query"]

        query.tap()
        query.typeText("swift\n")

        XCTAssertTrue(app.staticTexts["swift-notes"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["search.results"].exists)

        let portrait = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        portrait.name = "Search results portrait"
        portrait.lifetime = .keepAlways
        add(portrait)

        XCUIDevice.shared.orientation = .landscapeLeft
        let landscape = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                let frame = app.windows.firstMatch.frame
                return frame.width > frame.height
            },
            object: nil
        )
        await fulfillment(of: [landscape], timeout: 5)

        XCTAssertTrue(title.isHittable)

        let repository = app.staticTexts["swift-notes"]
        for _ in 0..<12 where !repository.isHittable {
            let scroll = app.scrollViews["search.scroll"]
            // Keep the drag above the floating tab bar in compact landscape layouts.
            let start = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let end = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
            start.press(forDuration: 0.1, thenDragTo: end)
        }

        XCTAssertTrue(repository.isHittable)

        let rotated = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        rotated.name = "Search results landscape"
        rotated.lifetime = .keepAlways
        add(rotated)
    }

    @MainActor
    func testPrimaryControlsExposeAccessibleLabelsAndValues() {
        continueAfterFailure = false
        let app = XCUIApplication()

        app.launchArguments = [
            "--ui-test-search-sample", "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
        ]
        app.launch()

        let query = app.textFields["search.query"]
        XCTAssertTrue(query.waitForExistence(timeout: 5))
        XCTAssertEqual(query.label, "Repository keyword")
        XCTAssertEqual(app.buttons["search.submit"].label, "Search")
        XCTAssertEqual(app.buttons["settings.open"].label, "Settings")
        XCTAssertTrue(app.tabBars.buttons["Search"].exists)
        XCTAssertTrue(app.tabBars.buttons["Favorites"].exists)

        query.tap()
        query.typeText("swift\n")

        let searchFavorite = app.buttons["favorite.1"]
        XCTAssertTrue(searchFavorite.waitForExistence(timeout: 5))
        XCTAssertEqual(searchFavorite.value as? String, "Not saved")
        XCTAssertEqual(searchFavorite.label, "Save sample-dev/swift-notes to favorites")

        app.buttons["repository.1"].tap()

        let detailsFavorite = app.buttons["favorite.1"]
        XCTAssertTrue(detailsFavorite.waitForExistence(timeout: 5))
        XCTAssertEqual(detailsFavorite.label, "Save sample-dev/swift-notes to favorites")
        XCTAssertTrue(app.navigationBars["Details"].buttons.firstMatch.exists)
    }
}
