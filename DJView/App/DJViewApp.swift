import SwiftUI
import SwiftData
import Foundation

@main
struct DJViewApp: App {
    init() {
        if let support = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) {
            try? FileManager.default.createDirectory(
                at: support,
                withIntermediateDirectories: true
            )
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(isUITestingDark ? .dark : nil)
        }
        .modelContainer(for: [Book.self, Bookmark.self, TextNote.self, InkPage.self])
    }

    private var isUITestingDark: Bool {
        ProcessInfo.processInfo.arguments.contains("-ui-testing-dark")
    }
}
