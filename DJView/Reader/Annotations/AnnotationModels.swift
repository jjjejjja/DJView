import Foundation
import SwiftData

@Model
final class Bookmark {
    @Attribute(.unique) var id: UUID
    var sourcePage: Int
    var createdAt: Date
    var book: Book?

    init(id: UUID = UUID(), sourcePage: Int, createdAt: Date = .now) {
        self.id = id
        self.sourcePage = sourcePage
        self.createdAt = createdAt
    }
}

@Model
final class TextNote {
    @Attribute(.unique) var id: UUID
    var sourcePage: Int
    var x: Double
    var y: Double
    var text: String
    var createdAt: Date
    var book: Book?

    init(
        id: UUID = UUID(),
        sourcePage: Int,
        x: Double,
        y: Double,
        text: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.sourcePage = sourcePage
        self.x = x
        self.y = y
        self.text = text
        self.createdAt = createdAt
    }
}

@Model
final class InkPage {
    @Attribute(.unique) var id: UUID
    var sourcePage: Int
    @Attribute(.externalStorage) var drawingData: Data
    var updatedAt: Date
    var book: Book?

    init(
        id: UUID = UUID(),
        sourcePage: Int,
        drawingData: Data,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.sourcePage = sourcePage
        self.drawingData = drawingData
        self.updatedAt = updatedAt
    }
}
