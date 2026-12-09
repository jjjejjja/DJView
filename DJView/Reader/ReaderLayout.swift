import CoreGraphics
import Foundation
import DjVuKit

/// Как страницы файла отображаются в книге.
enum PageLayoutMode: String, Codable, CaseIterable, Sendable {
    /// Определять автоматически по пропорциям страниц.
    case automatic
    /// Одна страница файла — одна страница книги.
    case spread
    /// Горизонтальный скан содержит разворот: режем пополам.
    case splitSpread
}

/// Логическая страница книги: может быть половиной исходного скана.
struct LogicalPage: Sendable, Equatable {
    /// Порядковый номер логической страницы, начиная с нуля.
    let logicalIndex: Int
    let sourcePage: Int
    /// Нормализованный прямоугольник внутри исходной страницы (0…1).
    let crop: CGRect
    /// Размер логической страницы в пикселях исходного скана.
    let pixelSize: CGSize
}

enum ReaderLayout {
    private static let landscapeThreshold: Double = 1.12
    private static let splitMajority: Double = 0.6

    static func resolvedMode(_ mode: PageLayoutMode, infos: [DjVuPageInfo]) -> PageLayoutMode {
        switch mode {
        case .automatic:
            return suggestedMode(for: infos)
        case .spread, .splitSpread:
            return mode
        }
    }

    /// Если больше 60% страниц заметно шире, чем выше, — вероятно,
    /// это сканы разворотов.
    static func suggestedMode(for infos: [DjVuPageInfo]) -> PageLayoutMode {
        guard !infos.isEmpty else { return .spread }
        let landscape = infos.filter { isLandscape($0) }.count
        let ratio = Double(landscape) / Double(infos.count)
        return ratio >= splitMajority ? .splitSpread : .spread
    }

    static func logicalPages(for infos: [DjVuPageInfo], mode: PageLayoutMode) -> [LogicalPage] {
        let resolved = resolvedMode(mode, infos: infos)
        var pages: [LogicalPage] = []
        pages.reserveCapacity(resolved == .splitSpread ? infos.count * 2 : infos.count)

        for (index, info) in infos.enumerated() {
            let size = CGSize(width: CGFloat(info.width), height: CGFloat(info.height))
            let full = LogicalPage(
                logicalIndex: pages.count,
                sourcePage: index,
                crop: CGRect(x: 0, y: 0, width: 1, height: 1),
                pixelSize: size
            )

            guard resolved == .splitSpread, isLandscape(info) else {
                pages.append(full)
                continue
            }

            let halfSize = CGSize(width: size.width / 2, height: size.height)
            pages.append(
                LogicalPage(
                    logicalIndex: pages.count,
                    sourcePage: index,
                    crop: CGRect(x: 0, y: 0, width: 0.5, height: 1),
                    pixelSize: halfSize
                )
            )
            pages.append(
                LogicalPage(
                    logicalIndex: pages.count,
                    sourcePage: index,
                    crop: CGRect(x: 0.5, y: 0, width: 0.5, height: 1),
                    pixelSize: halfSize
                )
            )
        }

        return pages
    }

    /// Собирает логические страницы в экранные развороты.
    ///
    /// - `groupBySource == false`: обычный режим, страницы идут парами
    ///   с самого начала: (1–2), (3–4) и так далее.
    /// - `groupBySource == true`: скан-разворот, обе половины одной исходной
    ///   страницы всегда показываются вместе, а портретные страницы — отдельно.
    static func spreads(
        from pages: [LogicalPage],
        twoPage: Bool,
        groupBySource: Bool
    ) -> [[LogicalPage]] {
        guard !pages.isEmpty else { return [] }
        guard twoPage else { return pages.map { [$0] } }

        if groupBySource {
            var result: [[LogicalPage]] = []
            for page in pages {
                if var last = result.last,
                   last.first?.sourcePage == page.sourcePage,
                   last.count < 2 {
                    last.append(page)
                    result[result.count - 1] = last
                } else {
                    result.append([page])
                }
            }
            return result
        }

        var result: [[LogicalPage]] = []
        var index = 0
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

    private static func isLandscape(_ info: DjVuPageInfo) -> Bool {
        guard info.height > 0 else { return false }
        return Double(info.width) / Double(info.height) >= landscapeThreshold
    }
}
