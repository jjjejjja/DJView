import Foundation
import Observation
import PencilKit
import SwiftData

@Observable
final class AnnotationStore {
    private let context: ModelContext
    let book: Book
    private(set) var bookmarks: [Bookmark] = []
    private(set) var notes: [TextNote] = []
    private var inkPages: [Int: InkPage] = [:]

    init(context: ModelContext, book: Book) {
        self.context = context
        self.book = book
        reload()
    }

    func reload() {
        bookmarks = book.bookmarks.sorted { $0.createdAt < $1.createdAt }
        notes = book.textNotes.sorted { $0.createdAt < $1.createdAt }
        inkPages = Dictionary(
            book.inkPages.map { ($0.sourcePage, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    func bookmark(for sourcePage: Int) -> Bookmark? {
        bookmarks.first { $0.sourcePage == sourcePage }
    }

    func toggleBookmark(sourcePage: Int) {
        if let existing = bookmark(for: sourcePage) {
            context.delete(existing)
            bookmarks.removeAll { $0.id == existing.id }
        } else {
            let bookmark = Bookmark(sourcePage: sourcePage)
            bookmark.book = book
            context.insert(bookmark)
            bookmarks.append(bookmark)
            bookmarks.sort { $0.createdAt < $1.createdAt }
        }
        try? context.save()
    }

    @discardableResult
    func addNote(sourcePage: Int, x: Double, y: Double, text: String) -> TextNote {
        let note = TextNote(sourcePage: sourcePage, x: x, y: y, text: text)
        note.book = book
        context.insert(note)
        notes.append(note)
        notes.sort { $0.createdAt < $1.createdAt }
        try? context.save()
        return note
    }

    func updateNote(_ note: TextNote, text: String) {
        note.text = text
        try? context.save()
    }

    func deleteNote(_ note: TextNote) {
        context.delete(note)
        notes.removeAll { $0.id == note.id }
        try? context.save()
    }

    func inkDrawing(for sourcePage: Int) -> PKDrawing? {
        guard let page = inkPages[sourcePage] else { return nil }
        return try? PKDrawing(data: page.drawingData)
    }

    func saveInk(_ drawing: PKDrawing, sourcePage: Int) {
        let data = drawing.dataRepresentation()

        if let page = inkPages[sourcePage] {
            page.drawingData = data
            page.updatedAt = .now
        } else {
            let page = InkPage(sourcePage: sourcePage, drawingData: data)
            page.book = book
            context.insert(page)
            inkPages[sourcePage] = page
        }
        try? context.save()
    }

    func notes(on sourcePage: Int) -> [TextNote] {
        notes.filter { $0.sourcePage == sourcePage }
    }
}
