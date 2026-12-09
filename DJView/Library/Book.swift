import Foundation
import SwiftData

@Model
final class Book {
    @Attribute(.unique) var id: UUID
    var title: String
    var fileName: String
    var relativePath: String
    var addedAt: Date
    var lastOpenedAt: Date?

    /// Количество страниц в файле (0, пока метаданные не загружены).
    var pageCount: Int = 0

    /// Обложка в JPEG, извлекается из первой страницы при импорте.
    @Attribute(.externalStorage) var coverData: Data?

    /// Последняя прочитанная логическая страница.
    var lastLogicalPage: Int = 0

    /// Режим раскладки, выбранный для книги.
    var layoutModeRaw: String = PageLayoutMode.automatic.rawValue

    @Relationship(deleteRule: .cascade, inverse: \Bookmark.book)
    var bookmarks: [Bookmark] = []

    @Relationship(deleteRule: .cascade, inverse: \TextNote.book)
    var textNotes: [TextNote] = []

    @Relationship(deleteRule: .cascade, inverse: \InkPage.book)
    var inkPages: [InkPage] = []

    init(
        id: UUID = UUID(),
        title: String,
        fileName: String,
        relativePath: String,
        addedAt: Date = .now,
        lastOpenedAt: Date? = nil,
        pageCount: Int = 0,
        coverData: Data? = nil,
        lastLogicalPage: Int = 0,
        layoutModeRaw: String = PageLayoutMode.automatic.rawValue
    ) {
        self.id = id
        self.title = title
        self.fileName = fileName
        self.relativePath = relativePath
        self.addedAt = addedAt
        self.lastOpenedAt = lastOpenedAt
        self.pageCount = pageCount
        self.coverData = coverData
        self.lastLogicalPage = lastLogicalPage
        self.layoutModeRaw = layoutModeRaw
    }
}
