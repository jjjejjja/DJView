import SwiftUI
import SwiftData

@main
struct DJViewApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Book.self, Bookmark.self, TextNote.self, InkPage.self])
    }
}
