import Foundation

/// An error carrying a non-2xx HTTP status code returned by the backend.
///
/// Unlike a generic `URLError`, this preserves the status code so callers (and the
/// auth layer) can distinguish an expired/rejected identity (401) from other failures.
struct NetworkHTTPError: Error, LocalizedError, Equatable {
    let statusCode: Int
    let data: Data

    init(statusCode: Int, data: Data = Data()) {
        self.statusCode = statusCode
        self.data = data
    }

    /// True when the backend rejected the current identity (HTTP 401).
    var isUnauthorized: Bool { statusCode == 401 }

    var errorDescription: String? {
        switch statusCode {
        case 401:
            return "Your session has expired. Please sign in again."
        case 403:
            return "You don't have permission to perform this action."
        default:
            return "The server returned an unexpected response. Please try again later."
        }
    }
}

extension Notification.Name {
    /// Posted by the transport layer whenever the backend responds with HTTP 401, so the
    /// auth layer can force a sign-out. `object` is the originating `NetworkHTTPError`.
    static let minimalistDidReceiveUnauthorized = Notification.Name("MinimalistDidReceiveUnauthorized")
}