import CoreGraphics
import PencilKit

/// Пересчёт штрихов между холстом на экране и полной страницей исходного скана.
/// Хранение в координатах страницы позволяет не терять пометки при смене
/// раскладки, ориентации и разбиении скана-разворота.
enum InkCoordinates {
    static func canvasTransform(canvas: CGSize, page: CGSize, crop: CGRect) -> CGAffineTransform {
        let pageWidth = max(1, page.width * crop.width)
        let pageHeight = max(1, page.height * crop.height)
        let scaleX = canvas.width / pageWidth
        let scaleY = canvas.height / pageHeight

        return CGAffineTransform(
            a: scaleX,
            b: 0,
            c: 0,
            d: scaleY,
            tx: -page.width * crop.minX * scaleX,
            ty: -page.height * crop.minY * scaleY
        )
    }

    static func pageTransform(canvas: CGSize, page: CGSize, crop: CGRect) -> CGAffineTransform {
        let canvasWidth = max(1, canvas.width)
        let canvasHeight = max(1, canvas.height)
        let scaleX = page.width * crop.width / canvasWidth
        let scaleY = page.height * crop.height / canvasHeight

        return CGAffineTransform(
            a: scaleX,
            b: 0,
            c: 0,
            d: scaleY,
            tx: page.width * crop.minX,
            ty: page.height * crop.minY
        )
    }
}
