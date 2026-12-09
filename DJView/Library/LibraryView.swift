import SwiftUI
import SwiftData
import Foundation
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Book.addedAt, order: .reverse) private var books: [Book]

    @Binding var incomingURL: URL?

    @State private var isImporterPresented = false
    @State private var isImporting = false
    @State private var importError: String?

    private let columns = [
        GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 20)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                if books.isEmpty {
                    emptyState
                } else {
                    LazyVGrid(columns: columns, spacing: 24) {
                        ForEach(books) { book in
                            NavigationLink {
                                ReaderView(book: book)
                            } label: {
                                BookCell(book: book)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("book.cell")
                            .contextMenu {
                                Button(role: .destructive) {
                                    deleteBook(book)
                                } label: {
                                    Label("Удалить", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .accessibilityIdentifier("library.root")
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Библиотека")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isImporterPresented = true
                    } label: {
                        Label("Импортировать", systemImage: "plus")
                    }
                    .accessibilityIdentifier("library.import")
                }
            }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [.djvu],
                allowsMultipleSelection: true
            ) { result in
                handleImport(result)
            }
            .alert(
                "Не удалось импортировать",
                isPresented: Binding(
                    get: { importError != nil },
                    set: { newValue in
                        if !newValue {
                            importError = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {
                    importError = nil
                }
            } message: {
                Text(importError ?? "")
            }
            .overlay {
                if isImporting {
                    ProgressView("Импорт…")
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(.regularMaterial)
                        )
                }
            }
            .onChange(of: incomingURL) { _, newValue in
                guard let url = newValue else { return }
                incomingURL = nil
                Task {
                    await importURLs([url])
                }
            }
            .task {
                await seedForUITestsIfNeeded()
                await loadMissingMetadata()
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(.secondary)
            Text("Библиотека пуста")
                .font(.title2.weight(.semibold))
            Text("Добавьте книгу в формате DJVU, чтобы начать читать.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                isImporterPresented = true
            } label: {
                Label("Импортировать книгу", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("library.import.empty")
        }
        .padding(40)
        .frame(maxWidth: .infinity, minHeight: 420)
        .accessibilityIdentifier("library.empty")
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            importError = error.localizedDescription
        case .success(let urls):
            Task {
                await importURLs(urls)
            }
        }
    }

    @MainActor
    private func seedForUITestsIfNeeded() async {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("-ui-testing-seed") else { return }

        do {
            if arguments.contains("-ui-testing-reset") {
                let existingBooks = try context.fetch(FetchDescriptor<Book>())
                for book in existingBooks {
                    if let fileURL = try? BookImporter.fileURL(for: book.relativePath) {
                        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
                    }
                    context.delete(book)
                }
                try context.save()
            }

            let existing = try context.fetch(FetchDescriptor<Book>())
            guard existing.isEmpty else { return }

            guard let url = Bundle.main.url(forResource: "sample", withExtension: "djvu") else {
                return
            }

            let imported = try await Task.detached(priority: .userInitiated) {
                try BookImporter.importBook(from: url)
            }.value

            let book = Book(
                title: imported.title,
                fileName: imported.fileName,
                relativePath: imported.relativePath
            )
            context.insert(book)
            try context.save()
            await enrich(book)
        } catch {
            // Сидирование для UI-тестов не должно ронять приложение.
        }
    }

    @MainActor
    private func importURLs(_ urls: [URL]) async {
        guard !urls.isEmpty else { return }
        isImporting = true
        defer { isImporting = false }

        var failures: [String] = []

        for url in urls {
            do {
                let imported = try await Task.detached(priority: .userInitiated) {
                    try BookImporter.importBook(from: url)
                }.value

                let book = Book(
                    title: imported.title,
                    fileName: imported.fileName,
                    relativePath: imported.relativePath
                )
                context.insert(book)
                try context.save()
                await enrich(book)
            } catch {
                failures.append("\(url.lastPathComponent): \(error.localizedDescription)")
            }
        }

        if !failures.isEmpty {
            importError = failures.joined(separator: "\n")
        }
    }

    @MainActor
    private func enrich(_ book: Book) async {
        guard book.pageCount == 0 else { return }
        guard let metadata = await BookMetadata.load(relativePath: book.relativePath) else {
            return
        }
        book.pageCount = metadata.pageCount
        book.coverData = metadata.coverData
        book.layoutModeRaw = metadata.layoutMode.rawValue
        try? context.save()
    }

    @MainActor
    private func loadMissingMetadata() async {
        guard let books = try? context.fetch(FetchDescriptor<Book>()) else { return }
        for book in books where book.pageCount == 0 {
            await enrich(book)
        }
    }

    private func deleteBook(_ book: Book) {
        if let fileURL = try? BookImporter.fileURL(for: book.relativePath) {
            try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
        }
        context.delete(book)
        try? context.save()
    }
}
