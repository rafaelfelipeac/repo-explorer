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

        let title = app.staticTexts["search.title"]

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
        for _ in 0..<4 where !repository.isHittable {
            app.scrollViews.firstMatch.swipeUp()
        }

        XCTAssertTrue(repository.isHittable)

        let rotated = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        rotated.name = "Search results landscape"
        rotated.lifetime = .keepAlways
        add(rotated)
    }
}
