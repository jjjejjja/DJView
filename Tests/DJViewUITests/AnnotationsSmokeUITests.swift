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
        let bookmarkButton = app.buttons["reader.bookmark"]
        XCTAssertTrue(bookmarkButton.waitForExistence(timeout: 20), "Нет кнопки закладки")
        bookmarkButton.tap()
        app.buttons["reader.bookmarks"].tap()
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

        let strokeStart = app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.4))
        let strokeEnd = app.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.6))
        strokeStart.press(forDuration: 0.1, thenDragTo: strokeEnd)
        Thread.sleep(forTimeInterval: 1)
        attachScreenshot(named: "23-pen-drawing")

        let undo = app.buttons["pen.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10), "Нет кнопки отмены")
        XCTAssertTrue(undo.isEnabled, "Отмена недоступна после штриха")
        undo.tap()
        Thread.sleep(forTimeInterval: 1)
        attachScreenshot(named: "24-pen-undo")

        let redo = app.buttons["pen.redo"]
        XCTAssertTrue(redo.isEnabled, "Возврат недоступен после отмены")
        redo.tap()
        Thread.sleep(forTimeInterval: 1)
        attachScreenshot(named: "25-pen-redo")

        app.buttons["pen.done"].tap()
    }

    func testPenPaletteInDarkMode() throws {
        let app = XCUIApplication()
        app.launchArguments += [
            "-ui-testing",
            "-ui-testing-seed",
            "-ui-testing-reset",
            "-AppleInterfaceStyle",
            "Dark"
        ]
        app.launch()

        openReader(in: app)
        app.buttons["reader.pen"].tap()
        XCTAssertTrue(
            app.buttons["pen.done"].waitForExistence(timeout: 10),
            "Не открылась палитра ручки в тёмной теме"
        )
        attachScreenshot(named: "26-pen-dark")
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
