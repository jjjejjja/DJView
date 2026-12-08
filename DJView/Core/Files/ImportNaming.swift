import Foundation

enum ImportNaming {
    static func displayTitle(for fileName: String, fallback: String = "Без названия") -> String {
        let trimmed = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = (trimmed as NSString).deletingPathExtension
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return base.isEmpty ? fallback : base
    }
}
