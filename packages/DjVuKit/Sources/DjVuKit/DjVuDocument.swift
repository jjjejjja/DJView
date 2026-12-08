import Foundation
import CoreGraphics
import CDjVuLibre

/// Потокобезопасная обёртка над документом DjVu.
///
/// Декодер DjVu не является потокобезопасным, поэтому все вызовы
/// сериализуются актором. Тяжёлые операции (открытие, рендер) блокируют
/// исполнитель актора, но не главный поток.
public actor DjVuDocument {
    private let bridge: OpaquePointer
    public let sourceURL: URL

    public init(url: URL) throws {
        var errorBuffer = [CChar](repeating: 0, count: 512)
        let opened: OpaquePointer? = url.path.withCString { path in
            djvu_bridge_open(path, &errorBuffer, errorBuffer.count)
        }
        guard let opened else {
            throw DjVuError.openFailed(Self.decode(errorBuffer))
        }
        self.bridge = opened
        self.sourceURL = url
    }

    deinit {
        djvu_bridge_close(bridge)
    }

    /// Открывает документ на фоновом исполнителе.
    public static func open(url: URL) async throws -> DjVuDocument {
        try await Task.detached(priority: .userInitiated) {
            try DjVuDocument(url: url)
        }.value
    }

    public var pageCount: Int {
        Int(djvu_bridge_page_count(bridge))
    }

    public func pageInfo(at index: Int) throws -> DjVuPageInfo {
        guard index >= 0, index < pageCount else {
            throw DjVuError.invalidPage(index)
        }

        var width: Int32 = 0
        var height: Int32 = 0
        var dpi: Int32 = 0

        guard djvu_bridge_page_size(bridge, Int32(index), &width, &height, &dpi) != 0 else {
            throw DjVuError.engine(lastError())
        }

        return DjVuPageInfo(width: Int(width), height: Int(height), dpi: Int(dpi))
    }

    /// Информация о первых страницах — для автоопределения раскладки.
    public func sampledPageInfos(limit: Int = 12) throws -> [DjVuPageInfo] {
        let count = min(pageCount, max(1, limit))
        var result: [DjVuPageInfo] = []
        result.reserveCapacity(count)
        for index in 0..<count {
            result.append(try pageInfo(at: index))
        }
        return result
    }

    /// Информация обо всех страницах. Размеры читаются из INFO-чанков,
    /// без полного декодирования изображений.
    public func allPageInfos() throws -> [DjVuPageInfo] {
        let count = pageCount
        var result: [DjVuPageInfo] = []
        result.reserveCapacity(count)
        for index in 0..<count {
            result.append(try pageInfo(at: index))
        }
        return result
    }

    /// Рендерит страницу целиком с сохранением пропорций. Увеличение
    /// сверх натурального размера не выполняется.
    public func renderPage(
        at index: Int,
        maxPixelWidth: Int,
        maxPixelHeight: Int
    ) throws -> CGImage {
        try renderRegion(
            at: index,
            crop: CGRect(x: 0, y: 0, width: 1, height: 1),
            maxPixelWidth: maxPixelWidth,
            maxPixelHeight: maxPixelHeight
        )
    }

    /// Рендерит нормализованный прямоугольник страницы.
    /// `crop` задаётся в долях страницы: (0,0,0.5,1) — левая половина.
    public func renderRegion(
        at index: Int,
        crop: CGRect,
        maxPixelWidth: Int,
        maxPixelHeight: Int
    ) throws -> CGImage {
        let info = try pageInfo(at: index)
        let normalized = Self.normalizedCrop(crop)

        let cropWidth = Double(info.width) * Double(normalized.width)
        let cropHeight = Double(info.height) * Double(normalized.height)
        guard cropWidth >= 1, cropHeight >= 1 else {
            throw DjVuError.engine("Некорректный прямоугольник рендера")
        }

        let requestedWidth = Double(max(1, maxPixelWidth))
        let requestedHeight = Double(max(1, maxPixelHeight))
        let scale = min(1.0, min(requestedWidth / cropWidth, requestedHeight / cropHeight))
        guard scale > 0 else {
            throw DjVuError.engine("Некорректный масштаб рендера")
        }

        let cropX = Int((Double(info.width) * Double(normalized.minX)).rounded())
        let cropY = Int((Double(info.height) * Double(normalized.minY)).rounded())
        let cropPixelWidth = max(1, Int(cropWidth.rounded()))
        let cropPixelHeight = max(1, Int(cropHeight.rounded()))

        let estimatedWidth = max(1, Int((Double(cropPixelWidth) * scale).rounded()))
        let estimatedHeight = max(1, Int((Double(cropPixelHeight) * scale).rounded()))
        let bufferLength = (estimatedWidth + 8) * (estimatedHeight + 8) * 4

        var buffer = [UInt8](repeating: 0, count: bufferLength)
        var renderedWidth: Int32 = 0
        var renderedHeight: Int32 = 0

        let success: Bool = buffer.withUnsafeMutableBytes { raw in
            guard let base = raw.bindMemory(to: UInt8.self).baseAddress else {
                return false
            }
            return djvu_bridge_render_rect(
                bridge,
                Int32(index),
                scale,
                Int32(cropX),
                Int32(cropY),
                Int32(cropPixelWidth),
                Int32(cropPixelHeight),
                base,
                raw.count,
                &renderedWidth,
                &renderedHeight
            ) != 0
        }

        guard success else {
            throw DjVuError.engine(lastError())
        }

        return try Self.makeImage(
            from: buffer,
            width: Int(renderedWidth),
            height: Int(renderedHeight)
        )
    }

    private static func makeImage(from buffer: [UInt8], width: Int, height: Int) throws -> CGImage {
        guard width > 0, height > 0 else {
            throw DjVuError.engine("Пустое изображение страницы")
        }

        let data = Data(buffer)
        guard let provider = CGDataProvider(data: data as CFData) else {
            throw DjVuError.engine("Не удалось создать изображение страницы")
        }

        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)
            .union(.byteOrder32Big)

        guard let image = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        ) else {
            throw DjVuError.engine("Не удалось собрать CGImage")
        }

        return image
    }

    private func lastError() -> String {
        guard let message = djvu_bridge_error(bridge) else {
            return "Неизвестная ошибка DjVu"
        }
        return String(cString: message)
    }

    private static func normalizedCrop(_ rect: CGRect) -> CGRect {
        let x = min(max(rect.minX, 0), 1)
        let y = min(max(rect.minY, 0), 1)
        let width = min(max(rect.width, 0.0001), 1 - x)
        let height = min(max(rect.height, 0.0001), 1 - y)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    private static func decode(_ buffer: [CChar]) -> String {
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        let text = String(decoding: bytes, as: UTF8.self)
        return text.isEmpty ? "неизвестная ошибка" : text
    }
}
