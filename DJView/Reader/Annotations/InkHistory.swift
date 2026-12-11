import Foundation
import Observation
import PencilKit

@Observable
final class InkHistory {
    private(set) var canUndo = false
    private(set) var canRedo = false

    @ObservationIgnored weak var canvasView: PKCanvasView?
    @ObservationIgnored private var activeSave: ((PKDrawing) -> Void)?

    /// Вызывается при создании холста. Активный холст не перехватывается:
    /// на развороте их два, и активным становится тот, на котором рисуют.
    func attach(_ view: PKCanvasView) {
        if canvasView == nil {
            canvasView = view
            canUndo = false
            canRedo = false
        }
        if canvasView === view {
            refresh()
        }
    }

    /// Холст стал активным — на нём начали рисовать.
    func activate(_ view: PKCanvasView, save: @escaping (PKDrawing) -> Void) {
        if canvasView !== view {
            canvasView = view
            canUndo = false
            canRedo = false
        }
        activeSave = save
        refresh()
    }

    func refresh() {
        canUndo = canvasView?.undoManager?.canUndo ?? false
        canRedo = canvasView?.undoManager?.canRedo ?? false
    }

    func undo() {
        guard let canvasView, canvasView.undoManager?.canUndo == true else { return }
        canvasView.undoManager?.undo()
        notifyDrawingChanged()
    }

    func redo() {
        guard let canvasView, canvasView.undoManager?.canRedo == true else { return }
        canvasView.undoManager?.redo()
        notifyDrawingChanged()
    }

    func reset() {
        canvasView = nil
        activeSave = nil
        canUndo = false
        canRedo = false
    }

    private func notifyDrawingChanged() {
        if let drawing = canvasView?.drawing {
            activeSave?(drawing)
        }
        refresh()
    }
}
