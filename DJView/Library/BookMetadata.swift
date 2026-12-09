import Foundation
import UIKit
import DjVuKit

struct BookMetadata {
    let pageCount: Int
    let coverData: Data?
    let layoutMode: PageLayoutMode

    static func load(relativePath: String) async -> BookMetadata? {
        guard let url = try? BookImporter.fileURL(for: relativePath) else {
            return nil
        }
        guard let document = try? await DjVuDocument.open(url: url) else {
            return nil
        }

        let pageCount = await document.pageCount
        guard pageCount > 0 else {
            return nil
        }

        let sampled = (try? await document.sampledPageInfos(limit: 24)) ?? []
        let layoutMode = ReaderLayout.suggestedMode(for: sampled)

        var coverData: Data?
        if let image = try? await document.renderPage(at: 0, maxPixelWidth: 600, maxPixelHeight: 900) {
            coverData = UIImage(cgImage: image).jpegData(compressionQuality: 0.82)
        }

        return BookMetadata(pageCount: pageCount, coverData: coverData, layoutMode: layoutMode)
    }
}
