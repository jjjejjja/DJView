import SwiftUI
import PencilKit

struct InkLayer: View {
    let page: LogicalPage
    let model: ReaderModel
    let annotations: AnnotationStore
    let history: InkHistory
    let canvasSize: CGSize
    let color: Color
    let isEraser: Bool

    private var fullPageSize: CGSize {
        guard model.pageInfos.indices.contains(page.sourcePage) else {
            return CGSize(width: 1000, height: 1000)
        }
        let info = model.pageInfos[page.sourcePage]
        return CGSize(width: CGFloat(info.width), height: CGFloat(info.height))
    }

    private var initialDrawing: PKDrawing {
        guard let stored = annotations.inkDrawing(for: page.sourcePage) else {
            return PKDrawing()
        }
        return stored.transformed(
            using: InkCoordinates.canvasTransform(
                canvas: canvasSize,
                page: fullPageSize,
                crop: page.crop
            )
        )
    }

    private var tool: PKTool {
        if isEraser {
            return PKEraserTool(.vector)
        }
        return PKInkingTool(.pen, color: UIColor(color), width: 3)
    }

    var body: some View {
        PencilCanvas(
            drawing: initialDrawing,
            tool: tool,
            history: history
        ) { canvasDrawing in
            save(canvasDrawing)
        }
        .id("\(page.logicalIndex)-\(Int(canvasSize.width))-\(Int(canvasSize.height))")
    }

    private func save(_ canvasDrawing: PKDrawing) {
        let fullPageDrawing = canvasDrawing.transformed(
            using: InkCoordinates.pageTransform(
                canvas: canvasSize,
                page: fullPageSize,
                crop: page.crop
            )
        )
        annotations.saveInk(fullPageDrawing, sourcePage: page.sourcePage)
    }
}
