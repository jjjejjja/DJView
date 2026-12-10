import SwiftUI

enum PenColor: String, CaseIterable, Identifiable {
    case red
    case blue
    case green
    case orange
    case black

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .red: return .red
        case .blue: return .blue
        case .green: return .green
        case .orange: return .orange
        case .black: return .black
        }
    }
}

struct PenPalette: View {
    @Binding var selected: PenColor
    @Binding var isEraser: Bool
    let onPrevious: (() -> Void)?
    let onNext: (() -> Void)?
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let onPrevious {
                Button(action: onPrevious) {
                    Image(systemName: "chevron.left")
                }
                .accessibilityIdentifier("pen.previous")
            }

            ForEach(PenColor.allCases) { penColor in
                Button {
                    selected = penColor
                    isEraser = false
                } label: {
                    Circle()
                        .fill(penColor.color)
                        .frame(width: 24, height: 24)
                        .overlay {
                            Circle()
                                .strokeBorder(.white, lineWidth: selected == penColor && !isEraser ? 2 : 0)
                        }
                }
                .accessibilityLabel("Цвет: \(penColor.rawValue)")
            }

            Divider()
                .frame(height: 24)

            Button {
                isEraser.toggle()
            } label: {
                Image(systemName: isEraser ? "eraser.fill" : "eraser")
                    .foregroundStyle(isEraser ? .primary : .secondary)
            }
            .accessibilityLabel("Ластик")

            if let onNext {
                Button(action: onNext) {
                    Image(systemName: "chevron.right")
                }
                .accessibilityIdentifier("pen.next")
            }

            Button("Готово", action: onClose)
                .font(.subheadline.weight(.semibold))
                .accessibilityIdentifier("pen.done")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
    }
}
