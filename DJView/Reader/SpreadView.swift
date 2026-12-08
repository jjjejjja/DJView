import SwiftUI

struct SpreadView: View {
    let spread: [LogicalPage]
    let model: ReaderModel

    var body: some View {
        GeometryReader { proxy in
            let spacing: CGFloat = spread.count > 1 ? 6 : 0
            let horizontalPadding: CGFloat = spread.count > 1 ? 10 : 0
            let availableWidth = max(1, proxy.size.width - horizontalPadding * 2 - spacing * CGFloat(max(0, spread.count - 1)))
            let pageWidth = availableWidth / CGFloat(max(1, spread.count))

            HStack(spacing: spacing) {
                ForEach(spread, id: \.logicalIndex) { page in
                    PageImageView(page: page, model: model)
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

    @Environment(\.displayScale) private var displayScale
    @State private var image: CGImage?
    @State private var didFail = false

    var body: some View {
        GeometryReader { proxy in
            let target = CGSize(
                width: max(1, proxy.size.width * displayScale),
                height: max(1, proxy.size.height * displayScale)
            )

            ZStack {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                } else if didFail {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(.white.opacity(0.5))
                } else {
                    ProgressView()
                        .tint(.white)
                }
            }
            .task(id: renderKey(target)) {
                image = nil
                didFail = false
                let rendered = await model.image(for: page, pixelSize: target)
                image = rendered
                didFail = rendered == nil
            }
        }
    }

    private func renderKey(_ size: CGSize) -> String {
        "\(page.logicalIndex)|\(Int(size.width / 32))x\(Int(size.height / 32))"
    }
}
