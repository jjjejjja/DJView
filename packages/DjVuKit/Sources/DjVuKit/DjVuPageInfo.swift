import Foundation
import CoreGraphics

public struct DjVuPageInfo: Sendable, Equatable {
    public let width: Int
    public let height: Int
    public let dpi: Int

    public init(width: Int, height: Int, dpi: Int) {
        self.width = width
        self.height = height
        self.dpi = dpi
    }

    public var aspectRatio: CGFloat {
        guard height > 0 else { return 1 }
        return CGFloat(width) / CGFloat(height)
    }
}
