import Foundation

public enum DjVuError: LocalizedError, Equatable {
    case openFailed(String)
    case engine(String)
    case invalidPage(Int)

    public var errorDescription: String? {
        switch self {
        case .openFailed(let message):
            return "Не удалось открыть DjVu: \(message)"
        case .engine(let message):
            return message
        case .invalidPage(let index):
            return "Страница \(index + 1) вне диапазона"
        }
    }
}
