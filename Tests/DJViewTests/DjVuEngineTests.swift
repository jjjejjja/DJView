import XCTest
import DjVuKit

final class DjVuEngineTests: XCTestCase {
    private func fixtureURL() throws -> URL {
        try XCTUnwrap(
            Bundle(for: DjVuEngineTests.self).url(forResource: "sample", withExtension: "djvu"),
            "Не найден тестовый файл sample.djvu"
        )
    }

    func testPageCountAndPageInfo() async throws {
        let document = try await DjVuDocument.open(url: fixtureURL())

        let pageCount = await document.pageCount
        XCTAssertEqual(pageCount, 31)

        let info = try await document.pageInfo(at: 0)
        XCTAssertGreaterThan(info.width, 0)
        XCTAssertGreaterThan(info.height, 0)
        XCTAssertGreaterThan(info.dpi, 0)
    }

    func testRendersFirstPage() async throws {
        let document = try await DjVuDocument.open(url: fixtureURL())
        let image = try await document.renderPage(at: 0, maxPixelWidth: 800, maxPixelHeight: 1000)

        XCTAssertGreaterThan(image.width, 0)
        XCTAssertGreaterThan(image.height, 0)
        XCTAssertLessThanOrEqual(image.width, 800)
        XCTAssertLessThanOrEqual(image.height, 1000)
    }

    func testRendersHalfPageCrop() async throws {
        let document = try await DjVuDocument.open(url: fixtureURL())

        let left = try await document.renderRegion(
            at: 0,
            crop: CGRect(x: 0, y: 0, width: 0.5, height: 1),
            maxPixelWidth: 600,
            maxPixelHeight: 900
        )
        let right = try await document.renderRegion(
            at: 0,
            crop: CGRect(x: 0.5, y: 0, width: 0.5, height: 1),
            maxPixelWidth: 600,
            maxPixelHeight: 900
        )
        let full = try await document.renderPage(at: 0, maxPixelWidth: 600, maxPixelHeight: 900)

        XCTAssertGreaterThan(left.width, 0)
        XCTAssertGreaterThan(right.width, 0)
        XCTAssertLessThanOrEqual(left.width, 600)
        XCTAssertLessThanOrEqual(left.height, 900)
        XCTAssertLessThan(left.width, full.width, "Половина страницы должна быть уже целой")
    }

    func testInvalidPageThrows() async throws {
        let document = try await DjVuDocument.open(url: fixtureURL())

        do {
            _ = try await document.pageInfo(at: 31)
            XCTFail("Ожидалась ошибка для страницы вне диапазона")
        } catch let error as DjVuError {
            XCTAssertEqual(error, .invalidPage(31))
        }
    }
}
