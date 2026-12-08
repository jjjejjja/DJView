import Foundation

struct ImportedBook: Sendable {
    let title: String
    let fileName: String
    let relativePath: String
}

enum BookImporter {
    static func importBook(from url: URL) throws -> ImportedBook {
        let secured = url.startAccessingSecurityScopedResource()
        defer {
            if secured {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let directory = try booksDirectory()
        let folderName = UUID().uuidString
        let folder = directory.appendingPathComponent(folderName, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let fileName = sanitizedFileName(url.lastPathComponent)
        let destination = folder.appendingPathComponent(fileName)
        try FileManager.default.copyItem(at: url, to: destination)

        return ImportedBook(
            title: ImportNaming.displayTitle(for: fileName),
            fileName: fileName,
            relativePath: "\(folderName)/\(fileName)"
        )
    }

    static func fileURL(for relativePath: String) throws -> URL {
        try booksDirectory().appendingPathComponent(relativePath)
    }

    static func booksDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = base.appendingPathComponent("Books", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func sanitizedFileName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallback = "book.djv"
        let safe = trimmed.isEmpty ? fallback : trimmed
        return safe
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
    }
}
