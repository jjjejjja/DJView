import XCTest
import CoreGraphics
import DjVuKit
@testable import DJView

final class ReaderLayoutTests: XCTestCase {
    private func portrait(_ width: Int = 1200, _ height: Int = 1750) -> DjVuPageInfo {
        DjVuPageInfo(width: width, height: height, dpi: 300)
    }

    private func landscape(_ width: Int = 2983, _ height: Int = 2332) -> DjVuPageInfo {
        DjVuPageInfo(width: width, height: height, dpi: 300)
    }

    func testPortraitBookUsesSpreadMode() {
        let infos = Array(repeating: portrait(), count: 10)
        XCTAssertEqual(ReaderLayout.suggestedMode(for: infos), .spread)
    }

    func testLandscapeMajorityDetectedAsSplitScan() {
        var infos = [portrait(), portrait()]
        infos.append(contentsOf: Array(repeating: landscape(), count: 8))
        XCTAssertEqual(ReaderLayout.suggestedMode(for: infos), .splitSpread)
    }

    func testFewLandscapePagesDoNotTriggerSplit() {
        var infos = Array(repeating: portrait(), count: 9)
        infos.append(landscape())
        XCTAssertEqual(ReaderLayout.suggestedMode(for: infos), .spread)
    }

    func testSplitProducesTwoLogicalPagesPerLandscapePage() {
        let infos = [portrait(), landscape()]
        let pages = ReaderLayout.logicalPages(for: infos, mode: .splitSpread)

        XCTAssertEqual(pages.count, 3)
        XCTAssertEqual(pages[0].sourcePage, 0)
        XCTAssertEqual(pages[0].crop, CGRect(x: 0, y: 0, width: 1, height: 1))

        XCTAssertEqual(pages[1].sourcePage, 1)
        XCTAssertEqual(pages[1].crop, CGRect(x: 0, y: 0, width: 0.5, height: 1))
        XCTAssertEqual(pages[2].crop, CGRect(x: 0.5, y: 0, width: 0.5, height: 1))

        XCTAssertEqual(pages[1].pixelSize.width, 2983.0 / 2, accuracy: 0.01)
        XCTAssertEqual(pages[1].pixelSize.height, 2332, accuracy: 0.01)
    }

    func testSpreadModeKeepsOneLogicalPagePerSourcePage() {
        let infos = [portrait(), landscape(), landscape()]
        let pages = ReaderLayout.logicalPages(for: infos, mode: .spread)

        XCTAssertEqual(pages.count, 3)
        for (index, page) in pages.enumerated() {
            XCTAssertEqual(page.sourcePage, index)
            XCTAssertEqual(page.crop, CGRect(x: 0, y: 0, width: 1, height: 1))
        }
    }
}
