import XCTest

final class JournalTests: XCTestCase {
    @MainActor
    func testOpenPhotoAndReturnToJournal() {
        let app = XCUIApplication()
        app.launch()

        let card = app.buttons["open-lake"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(app.scrollViews["detail-lake"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["journal-title"].waitForExistence(timeout: 5))
        XCTAssertTrue(card.isHittable)
    }

    @MainActor
    func testNativeEdgeSwipeReturnsToJournal() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["open-hills"].tap()
        XCTAssertTrue(app.scrollViews["detail-hills"].waitForExistence(timeout: 5))

        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.55))
        let finish = app.coordinate(withNormalizedOffset: CGVector(dx: 0.80, dy: 0.55))
        edge.press(forDuration: 0.05, thenDragTo: finish)
        XCTAssertTrue(app.staticTexts["journal-title"].waitForExistence(timeout: 5))
    }
}
