import SwiftUI
import UIKit

struct ReaderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var model: ReaderModel
    @State private var annotations: AnnotationStore?
    @State private var isSettingsPresented = false
    @State private var isBookmarksPresented = false
    @State private var isNotesPresented = false
    @State private var isAnnotating = false
    @State private var penColor: PenColor = .red
    @State private var isEraser = false

    init(book: Book) {
        _model = State(initialValue: ReaderModel(book: book))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            content
            if model.isChromeVisible {
                chrome
            }
            if isAnnotating {
                VStack {
                    Spacer()
                    PenPalette(
                        selected: $penColor,
                        isEraser: $isEraser,
                        onClose: { isAnnotating = false }
                    )
                    .padding(.bottom, 78)
                }
            }
        }
        .statusBarHidden(!model.isChromeVisible)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await model.load()
            if annotations == nil {
                annotations = AnnotationStore(context: context, book: model.book)
            }
        }
        .onChange(of: model.mode) { _, _ in
            model.persist(in: context)
        }
        .onDisappear {
            model.persist(in: context)
        }
        .sheet(isPresented: $isSettingsPresented) {
            ReaderSettingsSheet(model: model)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $isBookmarksPresented) {
            if let annotations {
                BookmarksSheet(store: annotations, model: model)
                    .presentationDetents([.medium, .large])
            }
        }
        .sheet(isPresented: $isNotesPresented) {
            if let annotations {
                NotesSheet(store: annotations, model: model)
                    .presentationDetents([.medium, .large])
            }
        }
        .background {
            VStack {
                Button("") { model.previous() }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                Button("") { model.next() }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                Button("") { model.next() }
                    .keyboardShortcut(.space, modifiers: [])
                Button("") { toggleCurrentBookmark() }
                    .keyboardShortcut("b", modifiers: .command)
            }
            .opacity(0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func toggleCurrentBookmark() {
        guard let annotations, let page = model.currentSourcePage else { return }
        annotations.toggleBookmark(sourcePage: page)
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .idle, .loading:
            VStack(spacing: 12) {
                ProgressView()
                    .tint(.white)
                Text("Открываю книгу…")
                    .foregroundStyle(.white.opacity(0.8))
            }
        case .failed(let message):
            VStack(spacing: 16) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(.orange)
                Text("Не удалось открыть книгу")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                Text(message)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)
                Button("Назад") { dismiss() }
                    .buttonStyle(.borderedProminent)
            }
            .padding(32)
        case .ready:
            GeometryReader { proxy in
                reader(proxy: proxy)
                    .onAppear {
                        model.setTwoPage(proxy.size.width >= 700)
                    }
                    .onChange(of: proxy.size.width) { _, width in
                        model.setTwoPage(width >= 700)
                    }
                    .onChange(of: model.spreadIndex) { _, _ in
                        let target = pixelSize(for: proxy.size)
                        model.prefetchNeighbors(displayPixelSize: target)
                        model.persist(in: context)
                    }
            }
        }
    }

    private func reader(proxy: GeometryProxy) -> some View {
        TabView(selection: Binding(
            get: { model.spreadIndex },
            set: { model.spreadIndex = $0 }
        )) {
            ForEach(Array(model.spreads.enumerated()), id: \.offset) { index, spread in
                SpreadView(
                    spread: spread,
                    model: model,
                    annotations: annotations,
                    isAnnotating: isAnnotating,
                    penColor: penColor,
                    isEraser: isEraser
                )
                .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .simultaneousGesture(
            SpatialTapGesture()
                .onEnded { value in
                    guard !isAnnotating else { return }
                    let relativeX = value.location.x / max(1, proxy.size.width)
                    if relativeX < 0.3 {
                        model.previous()
                    } else if relativeX > 0.7 {
                        model.next()
                    } else {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            model.isChromeVisible.toggle()
                        }
                    }
                }
        )
    }

    private func pixelSize(for size: CGSize) -> CGSize {
        let scale = UIScreen.main.scale
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    private var isCurrentPageBookmarked: Bool {
        guard let annotations, let page = model.currentSourcePage else { return false }
        return annotations.bookmark(for: page) != nil
    }

    private var chrome: some View {
        VStack {
            HStack(spacing: 16) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                }
                .accessibilityIdentifier("reader.back")

                Text(model.book.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                Spacer()

                if let annotations {
                    Button {
                        toggleCurrentBookmark()
                    } label: {
                        Image(systemName: isCurrentPageBookmarked ? "bookmark.fill" : "bookmark")
                    }
                    .accessibilityIdentifier("reader.bookmark")

                    Button {
                        isBookmarksPresented = true
                    } label: {
                        Image(systemName: "list.bullet")
                    }
                    .accessibilityIdentifier("reader.bookmarks")

                    Button {
                        isNotesPresented = true
                    } label: {
                        Image(systemName: "note.text")
                    }
                    .accessibilityIdentifier("reader.notes")

                    Button {
                        isAnnotating.toggle()
                    } label: {
                        Image(systemName: isAnnotating ? "pencil.tip.crop.circle.fill" : "pencil.tip.crop.circle")
                    }
                    .accessibilityIdentifier("reader.pen")
                }

                Button {
                    isSettingsPresented = true
                } label: {
                    Image(systemName: "textformat.size")
                }
                .accessibilityIdentifier("reader.settings")
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)

            Spacer()

            if case .ready = model.state {
                Text(model.pageLabel)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 18)
                    .accessibilityIdentifier("reader.pageLabel")
            }
        }
    }
}
