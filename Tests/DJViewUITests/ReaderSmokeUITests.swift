import XCTest

final class ReaderSmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testReaderSpreadAndPaging() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing", "-ui-testing-seed", "-ui-testing-reset"]
        app.launch()

        let cell = app.descendants(matching: .any)
            .matching(identifier: "book.cell")
            .firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 30), "Книга не появилась в библиотеке")
        attachScreenshot(named: "09-library-with-cover")
        cell.tap()

        let pageLabel = app.staticTexts["reader.pageLabel"]
        XCTAssertTrue(pageLabel.waitForExistence(timeout: 30), "Читалка не открылась")
        Thread.sleep(forTimeInterval: 4)
        let initialLabel = pageLabel.label
        XCTAssertFalse(initialLabel.isEmpty, "Номер страницы пуст")
        attachScreenshot(named: "10-reader-cover")

        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 3)
        attachScreenshot(named: "11-reader-landscape")

        app.pinch(withScale: 2.0, velocity: 1.0)
        let resetZoom = app.buttons["reader.resetZoom"]
        XCTAssertTrue(resetZoom.waitForExistence(timeout: 10), "Пинч-зум не включился")
        attachScreenshot(named: "14-reader-zoom")
        resetZoom.tap()
        Thread.sleep(forTimeInterval: 1)

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        let pageChanged = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label != %@", initialLabel),
            object: pageLabel
        )
        XCTAssertEqual(
            XCTWaiter().wait(for: [pageChanged], timeout: 15),
            .completed,
            "Тап по правому краю не перелистнул страницу"
        )
        Thread.sleep(forTimeInterval: 3)
        attachScreenshot(named: "12-reader-next-spread")

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap()
        let pageReturned = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", initialLabel),
            object: pageLabel
        )
        XCTAssertEqual(
            XCTWaiter().wait(for: [pageReturned], timeout: 15),
            .completed,
            "Тап по левому краю не вернул страницу"
        )
        Thread.sleep(forTimeInterval: 2)
        attachScreenshot(named: "13-reader-previous-spread")
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
