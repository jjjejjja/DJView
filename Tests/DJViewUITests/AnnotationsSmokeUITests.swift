import XCTest

final class AnnotationsSmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testBookmarkNoteAndPenPalette() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing", "-ui-testing-seed", "-ui-testing-reset"]
        app.launch()

        openReader(in: app)

        // Закладка
        app.buttons["reader.bookmark"].tap()
        let addBookmark = app.buttons["Поставить закладку"]
        if addBookmark.waitForExistence(timeout: 5) {
            addBookmark.tap()
        }
        app.buttons["reader.bookmark"].tap()
        let allBookmarks = app.buttons["Все закладки"]
        XCTAssertTrue(allBookmarks.waitForExistence(timeout: 10), "Нет пункта списка закладок")
        allBookmarks.tap()
        XCTAssertTrue(
            app.staticTexts["Страница 1"].waitForExistence(timeout: 10),
            "Закладка не появилась в списке"
        )
        attachScreenshot(named: "20-bookmarks-list")
        app.buttons["bookmarks.done"].tap()

        // Текстовая заметка
        app.buttons["reader.notes"].tap()
        app.buttons["notes.add"].tap()
        let editor = app.textViews.firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 10), "Не открылся редактор заметки")
        editor.tap()
        editor.typeText("Test note")
        app.buttons["notes.save"].tap()
        XCTAssertTrue(
            app.staticTexts["Test note"].waitForExistence(timeout: 10),
            "Заметка не появилась в списке"
        )
        attachScreenshot(named: "21-notes-list")
        app.buttons["notes.done"].tap()

        // Палитра ручки
        app.buttons["reader.pen"].tap()
        XCTAssertTrue(app.buttons["pen.done"].waitForExistence(timeout: 10), "Не открылась палитра ручки")
        attachScreenshot(named: "22-pen-palette")
        app.buttons["pen.done"].tap()
    }

    private func openReader(in app: XCUIApplication) {
        let cell = app.descendants(matching: .any)
            .matching(identifier: "book.cell")
            .firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 30), "Книга не появилась в библиотеке")
        cell.tap()
        XCTAssertTrue(
            app.staticTexts["reader.pageLabel"].waitForExistence(timeout: 30),
            "Читалка не открылась"
        )
    }

    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
