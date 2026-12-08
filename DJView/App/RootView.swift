import SwiftUI

struct RootView: View {
    @State private var incomingURL: URL?

    var body: some View {
        LibraryView(incomingURL: $incomingURL)
            .onOpenURL { url in
                incomingURL = url
            }
    }
}
