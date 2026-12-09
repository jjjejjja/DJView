import SwiftUI

struct BookmarksSheet: View {
    let store: AnnotationStore
    let model: ReaderModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if store.bookmarks.isEmpty {
                    ContentUnavailableView(
                        "Нет закладок",
                        systemImage: "bookmark",
                        description: Text("Добавьте закладку кнопкой на верхней панели.")
                    )
                } else {
                    List {
                        ForEach(store.bookmarks) { bookmark in
                            Button {
                                model.jump(toSourcePage: bookmark.sourcePage)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Страница \(bookmark.sourcePage + 1)")
                                        Text(bookmark.createdAt, style: .date)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .buttonStyle(.plain)
                            .swipeActions {
                                Button("Удалить", role: .destructive) {
                                    store.toggleBookmark(sourcePage: bookmark.sourcePage)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Закладки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                        .accessibilityIdentifier("bookmarks.done")
                }
            }
        }
    }
}
