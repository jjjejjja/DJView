import SwiftUI
import CoreGraphics

struct SpreadView: View {
    let spread: [LogicalPage]
    let model: ReaderModel
    let annotations: AnnotationStore?
    let history: InkHistory
    let isAnnotating: Bool
    let penColor: PenColor
    let isEraser: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onToggleChrome: () -> Void

    @State private var zoomScale: CGFloat = 1
    @State private var baseZoomScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero
    @State private var renderScale: CGFloat = 1

    private let maxZoom: CGFloat = 4

    var body: some View {
        GeometryReader { proxy in
            let spacing: CGFloat = spread.count > 1 ? 6 : 0
            let horizontalPadding: CGFloat = spread.count > 1 ? 10 : 0
            let availableWidth = max(1, proxy.size.width - horizontalPadding * 2 - spacing * CGFloat(max(0, spread.count - 1)))
            let pageWidth = availableWidth / CGFloat(max(1, spread.count))

            ZStack {
                HStack(spacing: spacing) {
                    ForEach(spread, id: \.logicalIndex) { page in
                        PageImageView(
                            page: page,
                            model: model,
                            annotations: annotations,
                            history: history,
                            isAnnotating: isAnnotating,
                            penColor: penColor,
                            isEraser: isEraser,
                            renderScale: renderScale
                        )
                        .frame(width: pageWidth)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, horizontalPadding)
                .scaleEffect(zoomScale)
                .offset(offset)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(Rectangle())
            .simultaneousGesture(magnificationGesture(container: proxy.size))
            .overlay {
                if !isAnnotating, zoomScale <= 1.01 {
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(pagingGesture)
                        .simultaneousGesture(tapGesture(container: proxy.size))
                        .simultaneousGesture(magnificationGesture(container: proxy.size))
                }
            }
            .overlay {
                if zoomScale > 1.01 {
                    panOverlay(container: proxy.size)
                        .simultaneousGesture(magnificationGesture(container: proxy.size))
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if zoomScale > 1.01 {
                    Button {
                        resetZoom()
                    } label: {
                        Image(systemName: "arrow.down.right.and.arrow.up.left")
                            .font(.caption.weight(.bold))
                            .padding(10)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .padding(16)
                    .accessibilityIdentifier("reader.resetZoom")
                }
            }
            .onChange(of: isAnnotating) { _, annotating in
                if annotating {
                    resetZoom()
                }
            }
            .onChange(of: spread.map(\.logicalIndex)) { _, _ in
                resetZoom()
            }
            .onChange(of: proxy.size) { _, newSize in
                offset = clampedOffset(offset, container: newSize, scale: zoomScale)
                baseOffset = offset
            }
        }
    }

    private func magnificationGesture(container: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                guard !isAnnotating else { return }
                zoomScale = min(maxZoom, max(1, baseZoomScale * value.magnification))
            }
            .onEnded { _ in
                guard !isAnnotating else {
                    resetZoom()
                    return
                }

                if zoomScale <= 1.01 {
                    resetZoom()
                } else {
                    baseZoomScale = zoomScale
                    offset = clampedOffset(offset, container: container, scale: zoomScale)
                    baseOffset = offset
                    renderScale = zoomScale
                }
            }
    }

    private var pagingGesture: some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { value in
                guard !isAnnotating, zoomScale <= 1.01 else { return }

                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 50, abs(dx) > abs(dy) * 1.5 else { return }

                if dx < 0 {
                    onNext()
                } else {
                    onPrevious()
                }
            }
    }

    private func tapGesture(container: CGSize) -> some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                guard !isAnnotating, zoomScale <= 1.01 else { return }

                let relativeX = value.location.x / max(1, container.width)
                if relativeX < 0.3 {
                    onPrevious()
                } else if relativeX > 0.7 {
                    onNext()
                } else {
                    onToggleChrome()
                }
            }
    }

    private func panOverlay(container: CGSize) -> some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        let proposed = CGSize(
                            width: baseOffset.width + value.translation.width,
                            height: baseOffset.height + value.translation.height
                        )
                        offset = clampedOffset(proposed, container: container, scale: zoomScale)
                    }
                    .onEnded { _ in
                        baseOffset = offset
                    }
            )
    }

    private func clampedOffset(_ value: CGSize, container: CGSize, scale: CGFloat) -> CGSize {
        let maxX = max(0, container.width * (scale - 1) / 2)
        let maxY = max(0, container.height * (scale - 1) / 2)
        return CGSize(
            width: min(max(value.width, -maxX), maxX),
            height: min(max(value.height, -maxY), maxY)
        )
    }

    private func resetZoom() {
        zoomScale = 1
        baseZoomScale = 1
        offset = .zero
        baseOffset = .zero
        renderScale = 1
    }
}

struct PageImageView: View {
    let page: LogicalPage
    let model: ReaderModel
    let annotations: AnnotationStore?
    let history: InkHistory
    let isAnnotating: Bool
    let penColor: PenColor
    let isEraser: Bool
    let renderScale: CGFloat

    @Environment(\.displayScale) private var displayScale
    @State private var image: CGImage?
    @State private var didFail = false

    var body: some View {
        GeometryReader { proxy in
            let fitted = fittedSize(in: proxy.size)
            let target = CGSize(
                width: max(1, fitted.width * displayScale * max(1, renderScale)),
                height: max(1, fitted.height * displayScale * max(1, renderScale))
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
                        history: history,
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
                let rendered = await model.image(for: page, pixelSize: target)
                if let rendered {
                    image = rendered
                    didFail = false
                } else if image == nil {
                    didFail = true
                }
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
