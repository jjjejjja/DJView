import SwiftUI
import PencilKit
import UIKit

struct PencilCanvas: UIViewRepresentable {
    let drawing: PKDrawing
    let tool: PKTool
    let history: InkHistory
    let onChange: (PKDrawing) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onChange: onChange)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let view = PKCanvasView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.tool = tool
        view.drawing = drawing
        view.delegate = context.coordinator

        context.coordinator.history = history
        context.coordinator.canvasView = view
        history.attach(view)
        context.coordinator.applyDrawingPolicy()
        return view
    }

    func updateUIView(_ view: PKCanvasView, context: Context) {
        context.coordinator.onChange = onChange
        context.coordinator.history = history
        context.coordinator.canvasView = view
        history.attach(view)
        context.coordinator.applyDrawingPolicy()
        view.tool = tool
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        weak var canvasView: PKCanvasView?
        var history: InkHistory?
        var onChange: (PKDrawing) -> Void
        private var observer: NSObjectProtocol?

        init(onChange: @escaping (PKDrawing) -> Void) {
            self.onChange = onChange
            super.init()

            // Пользователь может поменять «Только Apple Pencil» в настройках
            // iPad, пока приложение свёрнуто. При возврате перечитываем политику.
            observer = NotificationCenter.default.addObserver(
                forName: UIApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.applyDrawingPolicy()
            }
        }

        deinit {
            if let observer {
                NotificationCenter.default.removeObserver(observer)
            }
        }

        /// Повторяет системную настройку iPad:
        /// включено «Только Apple Pencil» — рисует только Pencil,
        /// выключено — рисует и палец.
        func applyDrawingPolicy() {
            guard let canvasView else { return }
            canvasView.drawingPolicy = UIPencilInteraction.prefersPencilOnlyDrawing
                ? .pencilOnly
                : .anyInput
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            history?.activate(canvasView, save: onChange)
            onChange(canvasView.drawing)
        }
    }
}
