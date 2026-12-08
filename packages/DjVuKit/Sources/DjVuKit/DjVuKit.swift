import Foundation

public enum DjVuKitError: LocalizedError {
    case engineUnavailable

    public var errorDescription: String? {
        switch self {
        case .engineUnavailable:
            return "Движок DjVu ещё не подключён (этап M1)."
        }
    }
}

/// Точка входа в движок DjVu.
///
/// На этапе M0 пакет служит заглушкой и фиксирует публичный API.
/// На этапе M1 сюда будет подключён DjVuLibre в виде бинарного таргета.
public enum DjVuKit {
    public static let isEngineAvailable = false
}
