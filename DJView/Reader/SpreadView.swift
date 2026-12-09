import SwiftUI
import CoreGraphics

struct SpreadView: View {
    let spread: [LogicalPage]
    let model: ReaderModel
    let annotations: AnnotationStore?
    let isAnnotating: Bool
    let penColor: PenColor
    let isEraser: Bool

    var body: some View {
        GeometryReader { proxy in
            let spacing: CGFloat = spread.count > 1 ? 6 : 0
            let horizontalPadding: CGFloat = spread.count > 1 ? 10 : 0
            let availableWidth = max(1, proxy.size.width - horizontalPadding * 2 - spacing * CGFloat(max(0, spread.count - 1)))
            let pageWidth = availableWidth / CGFloat(max(1, spread.count))

            HStack(spacing: spacing) {
                ForEach(spread, id: \.logicalIndex) { page in
                    PageImageView(
                        page: page,
                        model: model,
                        annotations: annotations,
                        isAnnotating: isAnnotating,
                        penColor: penColor,
                        isEraser: isEraser
                    )
                    .frame(width: pageWidth)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, horizontalPadding)
        }
    }
}

struct PageImageView: View {
    let page: LogicalPage
    let model: ReaderModel
    let annotations: AnnotationStore?
    let isAnnotating: Bool
    let penColor: PenColor
    let isEraser: Bool

    @Environment(\.displayScale) private var displayScale
    @State private var image: CGImage?
    @State private var didFail = false

    var body: some View {
        GeometryReader { proxy in
            let fitted = fittedSize(in: proxy.size)
            let target = CGSize(
                width: max(1, fitted.width * displayScale),
                height: max(1, fitted.height * displayScale)
            )
            let pins = notePins(fitted: fitted, container: proxy.size)

            ZStack {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: fitted.width, height: fitted.height)
                } else if didFail {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(.white.opacity(0.5))
                } else {
                    ProgressView()
                        .tint(.white)
                }

                ForEach(pins) { pin in
                    Image(systemName: "note.text")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.black.opacity(0.8))
                        .padding(5)
                        .background(.yellow.opacity(0.92), in: Circle())
                        .position(pin.position)
                        .allowsHitTesting(false)
                }

                if isAnnotating, let annotations {
                    InkLayer(
                        page: page,
                        model: model,
                        annotations: annotations,
                        canvasSize: fitted,
                        color: penColor.color,
                        isEraser: isEraser
                    )
                    .frame(width: fitted.width, height: fitted.height)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .task(id: renderKey(target)) {
                image = nil
                didFail = false
                let rendered = await model.image(for: page, pixelSize: target)
                image = rendered
                didFail = rendered == nil
            }
        }
    }

    private func fittedSize(in available: CGSize) -> CGSize {
        let pixelWidth = max(1, page.pixelSize.width)
        let pixelHeight = max(1, page.pixelSize.height)
        let aspect = pixelWidth / pixelHeight

        let width = available.width
        let height = width / aspect
        if height <= available.height {
            return CGSize(width: width, height: height)
        }
        return CGSize(width: available.height * aspect, height: available.height)
    }

    private func notePins(fitted: CGSize, container: CGSize) -> [NotePin] {
        guard let annotations else { return [] }
        let crop = page.crop
        guard crop.width > 0, crop.height > 0 else { return [] }

        let originX = (container.width - fitted.width) / 2
        let originY = (container.height - fitted.height) / 2

        return annotations.notes(on: page.sourcePage).compactMap { note in
            guard note.x >= crop.minX, note.x <= crop.maxX,
                  note.y >= crop.minY, note.y <= crop.maxY else {
                return nil
            }
            let localX = (note.x - crop.minX) / crop.width
            let localY = (note.y - crop.minY) / crop.height
            return NotePin(
                id: note.id,
                position: CGPoint(
                    x: originX + localX * fitted.width,
                    y: originY + localY * fitted.height
                )
            )
        }
    }

    private func renderKey(_ size: CGSize) -> String {
        "\(page.logicalIndex)|\(Int(size.width / 32))x\(Int(size.height / 32))"
    }
}

private struct NotePin: Identifiable {
    let id: UUID
    let position: CGPoint
}
