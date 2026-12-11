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
    let history: InkHistory
    let onPrevious: (() -> Void)?
    let onNext: (() -> Void)?
    let onClose: () -> Void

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
                    ZStack {
                        Circle()
                            .strokeBorder(.black, lineWidth: 2)
                            .frame(width: 30, height: 30)
                            .opacity(selected == penColor && !isEraser ? 1 : 0)

                        Circle()
                            .fill(penColor.color)
                            .frame(width: 24, height: 24)
                    }
                    .frame(width: 30, height: 30)
                }
                .accessibilityLabel("Цвет: \(penColor.rawValue)")
            }

            Rectangle()
                .fill(.black.opacity(0.16))
                .frame(width: 1, height: 22)
                .padding(.horizontal, 2)

            Button {
                history.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .disabled(!history.canUndo)
            .opacity(history.canUndo ? 1 : 0.35)
            .accessibilityIdentifier("pen.undo")
            .accessibilityLabel("Отменить")

            Button {
                history.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .disabled(!history.canRedo)
            .opacity(history.canRedo ? 1 : 0.35)
            .accessibilityIdentifier("pen.redo")
            .accessibilityLabel("Вернуть отменённое")

            Button {
                isEraser.toggle()
            } label: {
                Image(systemName: isEraser ? "eraser.fill" : "eraser")
                    .foregroundStyle(isEraser ? .black : .black.opacity(0.45))
                    .frame(width: 28, height: 28)
                    .background(
                        isEraser ? Color.black.opacity(0.12) : Color.clear,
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
                .foregroundStyle(.black)
                .accessibilityIdentifier("pen.done")
        }
        .font(.body.weight(.medium))
        .foregroundStyle(.black)
        .tint(.black)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background {
            Capsule()
                .fill(Color(white: 0.96))
        }
        .overlay {
            Capsule()
                .strokeBorder(.black.opacity(0.12), lineWidth: 0.5)
        }
        .shadow(color: .black.opacity(0.28), radius: 14, x: 0, y: 5)
    }
}
