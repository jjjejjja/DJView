import XCTest

final class ReaderSmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testReaderSpreadAndPaging() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing", "-ui-testing-seed"]
        app.launch()

        let cell = app.descendants(matching: .any)
            .matching(identifier: "book.cell")
            .firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 30), "Книга не появилась в библиотеке")
        cell.tap()

        let pageLabel = app.staticTexts["reader.pageLabel"]
        XCTAssertTrue(pageLabel.waitForExistence(timeout: 30), "Читалка не открылась")
        Thread.sleep(forTimeInterval: 4)
        attachScreenshot(named: "10-reader-cover")

        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 3)
        attachScreenshot(named: "11-reader-landscape")

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 4)
        attachScreenshot(named: "12-reader-next-spread")

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap()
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
