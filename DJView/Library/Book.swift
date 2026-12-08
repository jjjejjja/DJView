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

    init(
        id: UUID = UUID(),
        title: String,
        fileName: String,
        relativePath: String,
        addedAt: Date = .now,
        lastOpenedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.fileName = fileName
        self.relativePath = relativePath
        self.addedAt = addedAt
        self.lastOpenedAt = lastOpenedAt
    }
}
