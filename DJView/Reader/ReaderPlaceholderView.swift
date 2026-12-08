import SwiftUI

struct ReaderPlaceholderView: View {
    let book: Book

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "book")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.secondary)
            Text(book.title)
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("Читалка появится на этапах M1–M2: сначала движок DjVu и рендер страниц, затем разворот и листание.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("reader.placeholder")
    }
}
