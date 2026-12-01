import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testWelcomeSurvivesRotation() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let title = app.staticTexts["welcome.title"]
        let description = app.staticTexts["welcome.description"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Repo Explorer")
        XCTAssertTrue(title.isHittable)
        XCTAssertEqual(
            description.label,
            "Discover GitHub repositories and keep your favorites close."
        )
        XCTAssertTrue(description.isHittable)
        let portrait = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        portrait.name = "Welcome portrait"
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
        if !description.isHittable {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(description.isHittable)
        let rotated = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        rotated.name = "Welcome landscape"
        rotated.lifetime = .keepAlways
        add(rotated)
    }
}
