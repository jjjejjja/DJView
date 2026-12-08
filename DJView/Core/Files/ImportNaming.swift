import Foundation

enum ImportNaming {
    static func displayTitle(for fileName: String, fallback: String = "Без названия") -> String {
        let base = (fileName as NSString).deletingPathExtension
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return base.isEmpty ? fallback : base
    }
}
