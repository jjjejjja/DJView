import XCTest
@testable import DJView

final class ImportNamingTests: XCTestCase {
    func testRemovesExtension() {
        XCTAssertEqual(ImportNaming.displayTitle(for: "Война и мир.djvu"), "Война и мир")
    }

    func testKeepsDotsInName() {
        XCTAssertEqual(ImportNaming.displayTitle(for: "Том 1.2.djv"), "Том 1.2")
    }

    func testFallsBackForEmptyName() {
        XCTAssertEqual(ImportNaming.displayTitle(for: ""), "Без названия")
    }

    func testTrimsWhitespace() {
        XCTAssertEqual(ImportNaming.displayTitle(for: "  Книга.djvu  "), "Книга")
    }
}
