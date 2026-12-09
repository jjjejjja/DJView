import XCTest
import CoreGraphics
@testable import DJView

final class InkCoordinatesTests: XCTestCase {
    func testCanvasAndPageTransformsRoundTrip() {
        let canvas = CGSize(width: 320, height: 460)
        let page = CGSize(width: 2400, height: 3200)
        let crop = CGRect(x: 0.5, y: 0, width: 0.5, height: 1)

        let toPage = InkCoordinates.pageTransform(canvas: canvas, page: page, crop: crop)
        let toCanvas = InkCoordinates.canvasTransform(canvas: canvas, page: page, crop: crop)

        let canvasPoint = CGPoint(x: 80, y: 120)
        let pagePoint = canvasPoint.applying(toPage)
        let roundTrip = pagePoint.applying(toCanvas)

        XCTAssertEqual(roundTrip.x, canvasPoint.x, accuracy: 0.001)
        XCTAssertEqual(roundTrip.y, canvasPoint.y, accuracy: 0.001)
    }

    func testRightHalfMapsIntoRightPageSide() {
        let canvas = CGSize(width: 300, height: 400)
        let page = CGSize(width: 2000, height: 3000)
        let crop = CGRect(x: 0.5, y: 0, width: 0.5, height: 1)

        let toPage = InkCoordinates.pageTransform(canvas: canvas, page: page, crop: crop)
        let leftTop = CGPoint(x: 0, y: 0).applying(toPage)
        let rightBottom = CGPoint(x: 300, y: 400).applying(toPage)

        XCTAssertEqual(leftTop.x, 1000, accuracy: 0.001)
        XCTAssertEqual(rightBottom.x, 2000, accuracy: 0.001)
        XCTAssertEqual(rightBottom.y, 3000, accuracy: 0.001)
    }
}
