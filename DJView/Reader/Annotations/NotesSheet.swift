import SwiftUI

struct NotesSheet: View {
    let store: AnnotationStore
    let model: ReaderModel

    @Environment(\.dismiss) private var dismiss
    @State private var isEditorPresented = false
    @State private var editingNote: TextNote?
    @State private var draftText = ""

    var body: some View {
        NavigationStack {
            Group {
                if store.notes.isEmpty {
                    ContentUnavailableView(
                        "Нет заметок",
                        systemImage: "note.text",
                        description: Text("Добавьте текстовую заметку к текущей странице.")
                    )
                } else {
                    List {
                        ForEach(store.notes) { note in
                            Button {
                                editingNote = note
                                draftText = note.text
                                isEditorPresented = true
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(note.text)
                                        .lineLimit(3)
                                    Text("Страница \(note.sourcePage + 1)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            .swipeActions {
                                Button("Удалить", role: .destructive) {
                                    store.deleteNote(note)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Заметки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        editingNote = nil
                        draftText = ""
                        isEditorPresented = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("notes.add")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                        .accessibilityIdentifier("notes.done")
                }
            }
            .sheet(isPresented: $isEditorPresented) {
                NoteEditor(
                    text: $draftText,
                    onSave: saveDraft,
                    onCancel: {
                        isEditorPresented = false
                    }
                )
                .presentationDetents([.medium, .large])
            }
        }
    }

    private func saveDraft() {
        if let note = editingNote {
            store.updateNote(note, text: draftText)
        } else if let page = model.currentSourcePage {
            let anchor = model.currentNoteAnchor
            store.addNote(sourcePage: page, x: anchor.x, y: anchor.y, text: draftText)
        }
        isEditorPresented = false
    }
}

private struct NoteEditor: View {
    @Binding var text: String
    let onSave: () -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .padding(12)
                .navigationTitle("Заметка")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Отмена", action: onCancel)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Сохранить", action: onSave)
                            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .accessibilityIdentifier("notes.save")
                    }
                }
        }
    }
}
