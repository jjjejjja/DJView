import SwiftUI
import UIKit

struct BookCell: View {
    let book: Book

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                if let cover = coverImage {
                    Image(uiImage: cover)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.16, green: 0.24, blue: 0.42),
                                    Color(red: 0.09, green: 0.13, blue: 0.24)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    VStack(spacing: 6) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 34, weight: .light))
                        Text("DJVU")
                            .font(.caption.weight(.bold))
                            .tracking(2)
                    }
                    .foregroundStyle(.white.opacity(0.85))
                }
            }
            .aspectRatio(3.0 / 4.0, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(.black.opacity(0.08), lineWidth: 0.5)
            }
            .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)

            Text(book.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            if book.pageCount > 0, book.lastLogicalPage > 0 {
                ProgressView(
                    value: Double(min(book.lastLogicalPage, book.pageCount)),
                    total: Double(book.pageCount)
                )
                .tint(.accentColor)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var coverImage: UIImage? {
        guard let data = book.coverData else { return nil }
        return UIImage(data: data)
    }

    private var subtitle: String {
        if book.pageCount > 0 {
            return "\(book.pageCount) стр."
        }
        return book.fileName
    }
}
