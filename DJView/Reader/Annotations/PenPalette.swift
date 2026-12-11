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
    @Environment(\.colorScheme) private var colorScheme

    @Binding var selected: PenColor
    @Binding var isEraser: Bool
    let history: InkHistory
    let onPrevious: (() -> Void)?
    let onNext: (() -> Void)?
    let onClose: () -> Void

    private var paletteBackground: Color {
        colorScheme == .dark ? Color(white: 0.24) : Color(.systemBackground)
    }

    var body: some View {
        HStack(spacing: 10) {
            if let onPrevious {
                Button(action: onPrevious) {
                    Image(systemName: "chevron.left")
                }
                .accessibilityIdentifier("pen.previous")
                .accessibilityLabel("Предыдущая страница")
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
                                .strokeBorder(
                                    .primary,
                                    lineWidth: selected == penColor && !isEraser ? 2 : 0
                                )
                        }
                }
                .accessibilityLabel("Цвет: \(penColor.rawValue)")
            }

            Rectangle()
                .fill(.primary.opacity(0.16))
                .frame(width: 1, height: 22)
                .padding(.horizontal, 2)

            Button {
                history.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .disabled(!history.canUndo)
            .accessibilityIdentifier("pen.undo")
            .accessibilityLabel("Отменить")

            Button {
                history.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .disabled(!history.canRedo)
            .accessibilityIdentifier("pen.redo")
            .accessibilityLabel("Вернуть отменённое")

            Button {
                isEraser.toggle()
            } label: {
                Image(systemName: isEraser ? "eraser.fill" : "eraser")
                    .foregroundStyle(isEraser ? .primary : .secondary)
                    .frame(width: 26, height: 26)
                    .background(
                        isEraser ? Color.primary.opacity(0.15) : Color.clear,
                        in: Circle()
                    )
            }
            .accessibilityLabel("Ластик")

            if let onNext {
                Button(action: onNext) {
                    Image(systemName: "chevron.right")
                }
                .accessibilityIdentifier("pen.next")
                .accessibilityLabel("Следующая страница")
            }

            Button("Готово", action: onClose)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .accessibilityIdentifier("pen.done")
        }
        .font(.body.weight(.medium))
        .foregroundStyle(.primary)
        .tint(.primary)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background {
            Capsule()
                .fill(paletteBackground)
        }
        .overlay {
            Capsule()
                .strokeBorder(.primary.opacity(0.18), lineWidth: 0.5)
        }
        .shadow(color: .black.opacity(0.28), radius: 14, x: 0, y: 5)
    }
}
