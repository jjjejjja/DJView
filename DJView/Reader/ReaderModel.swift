import CoreGraphics
import Foundation
import Observation
import SwiftData
import SwiftUI
import DjVuKit

@MainActor
@Observable
final class ReaderModel {
    enum LoadState {
        case idle
        case loading
        case ready
        case failed(String)
    }

    let book: Book
    private(set) var state: LoadState = .idle
    private(set) var pageInfos: [DjVuPageInfo] = []
    private(set) var logicalPages: [LogicalPage] = []
    private(set) var spreads: [[LogicalPage]] = []
    private(set) var isTwoPage = true

    var mode: PageLayoutMode = .automatic
    var spreadIndex = 0
    var isChromeVisible = true

    private var document: DjVuDocument?
    private let cache = NSCache<NSString, CGImage>()

    init(book: Book) {
        self.book = book
        cache.countLimit = 16
        cache.totalCostLimit = 220 * 1024 * 1024
    }

    func load() async {
        guard case .idle = state else { return }
        state = .loading

        do {
            let url = try BookImporter.fileURL(for: book.relativePath)
            let opened = try await DjVuDocument.open(url: url)
            let infos = try await opened.allPageInfos()

            guard !infos.isEmpty else {
                state = .failed("В книге нет страниц")
                return
            }

            document = opened
            pageInfos = infos
            mode = PageLayoutMode(rawValue: book.layoutModeRaw) ?? .automatic
            rebuildAll(anchor: book.lastLogicalPage)
            state = .ready
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func setMode(_ newMode: PageLayoutMode) {
        guard newMode != mode else { return }
        let anchor = currentAnchor
        mode = newMode
        rebuildAll(anchor: anchor)
    }

    func setTwoPage(_ value: Bool) {
        guard value != isTwoPage else { return }
        let anchor = currentAnchor
        isTwoPage = value
        rebuildSpreads(anchor: anchor)
    }

    func next() {
        guard spreadIndex + 1 < spreads.count else { return }
        spreadIndex += 1
    }

    func previous() {
        guard spreadIndex > 0 else { return }
        spreadIndex -= 1
    }

    var currentLogicalPage: Int {
        currentAnchor
    }

    var currentSourcePage: Int? {
        guard spreads.indices.contains(spreadIndex) else { return nil }
        return spreads[spreadIndex].first?.sourcePage
    }

    var currentNoteAnchor: (x: Double, y: Double) {
        guard spreads.indices.contains(spreadIndex), let page = spreads[spreadIndex].first else {
            return (0.5, 0.15)
        }
        return (
            Double(page.crop.minX + page.crop.width / 2),
            Double(page.crop.minY + page.crop.height * 0.15)
        )
    }

    func jump(toSourcePage sourcePage: Int) {
        guard let logical = logicalPages.first(where: { $0.sourcePage == sourcePage }) else {
            return
        }
        spreadIndex = Self.spreadIndex(
            forLogical: logical.logicalIndex,
            spreads: spreads,
            twoPage: isTwoPage
        )
    }

    func persist(in context: ModelContext) {
        guard case .ready = state else { return }
        book.lastLogicalPage = currentAnchor
        book.lastOpenedAt = .now
        book.layoutModeRaw = mode.rawValue
        try? context.save()
    }

    var pageLabel: String {
        guard spreads.indices.contains(spreadIndex) else { return "" }
        let spread = spreads[spreadIndex]
        let total = logicalPages.count

        if spread.count > 1,
           let first = spread.first?.logicalIndex,
           let last = spread.last?.logicalIndex {
            return "\(first + 1)–\(last + 1) из \(total)"
        }

        if let page = spread.first {
            return "\(page.logicalIndex + 1) из \(total)"
        }

        return ""
    }

    func image(for page: LogicalPage, pixelSize: CGSize) async -> CGImage? {
        guard let document else { return nil }

        let width = max(1, Int(pixelSize.width.rounded()))
        let height = max(1, Int(pixelSize.height.rounded()))
        let key = "\(page.sourcePage)|\(page.crop.minX)|\(page.crop.width)|\(width)x\(height)" as NSString

        if let cached = cache.object(forKey: key) {
            return cached
        }

        do {
            let image = try await document.renderRegion(
                at: page.sourcePage,
                crop: page.crop,
                maxPixelWidth: width,
                maxPixelHeight: height
            )
            cache.setObject(image, forKey: key, cost: image.bytesPerRow * image.height)
            return image
        } catch {
            return nil
        }
    }

    func prefetchNeighbors(displayPixelSize: CGSize) {
        guard case .ready = state else { return }

        for offset in [-1, 1] {
            let index = spreadIndex + offset
            guard spreads.indices.contains(index) else { continue }
            for page in spreads[index] {
                Task { _ = await self.image(for: page, pixelSize: displayPixelSize) }
            }
        }
    }

    private var currentAnchor: Int {
        guard spreads.indices.contains(spreadIndex) else { return 0 }
        return spreads[spreadIndex].first?.logicalIndex ?? 0
    }

    private func rebuildAll(anchor: Int) {
        logicalPages = ReaderLayout.logicalPages(for: pageInfos, mode: mode)
        rebuildSpreads(anchor: anchor)
    }

    private func rebuildSpreads(anchor: Int) {
        spreads = Self.buildSpreads(logicalPages, twoPage: isTwoPage)
        spreadIndex = Self.spreadIndex(forLogical: anchor, spreads: spreads, twoPage: isTwoPage)
    }

    private static func buildSpreads(_ pages: [LogicalPage], twoPage: Bool) -> [[LogicalPage]] {
        guard !pages.isEmpty else { return [] }
        guard twoPage else { return pages.map { [$0] } }

        var result: [[LogicalPage]] = [[pages[0]]]
        var index = 1
        while index < pages.count {
            var group = [pages[index]]
            if index + 1 < pages.count {
                group.append(pages[index + 1])
            }
            result.append(group)
            index += 2
        }
        return result
    }

    private static func spreadIndex(forLogical logical: Int, spreads: [[LogicalPage]], twoPage: Bool) -> Int {
        guard !spreads.isEmpty else { return 0 }
        if !twoPage {
            return min(max(0, logical), spreads.count - 1)
        }
        if logical <= 0 {
            return 0
        }
        return min((logical - 1) / 2 + 1, spreads.count - 1)
    }
}
