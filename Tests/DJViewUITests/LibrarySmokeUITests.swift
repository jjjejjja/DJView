import XCTest

final class LibrarySmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLibraryLayoutScreenshots() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing"]
        app.launch()

        let importButton = app.buttons["library.import"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 20), "Кнопка импорта не появилась")
        attachScreenshot(named: "01-library-portrait")

        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2.0)
        attachScreenshot(named: "02-library-landscape")

        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 1.0)
        attachScreenshot(named: "03-library-portrait-again")
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
