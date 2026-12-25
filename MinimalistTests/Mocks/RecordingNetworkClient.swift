import Foundation
@testable import Minimalist

/// A `NetworkPerformer` that records every request in order and serves canned responses
/// per call index, so multi-call flows (e.g. the guest→account cart merge) can be asserted.
final class RecordingNetworkClient: NetworkPerformer, @unchecked Sendable {
    private(set) var requests: [URLRequest] = []

    var lastRequest: URLRequest? { requests.last }

    /// Response returned for each successive call; the last entry repeats once exhausted.
    var responses: [Data]
    /// Error thrown instead of a response when set (unless `errorsAt` overrides per index).
    var mockError: Error?
    /// 0-based call indices at which an error is thrown (independent of `mockError`).
    var errorsAt: Set<Int> = []

    private var callCount = 0

    init(responses: [Data] = [], mockError: Error? = nil) {
        self.responses = responses
        self.mockError = mockError
    }

    func execute(request: URLRequest) async throws -> Data {
        requests.append(request)
        let index = callCount
        callCount += 1

        if errorsAt.contains(index) {
            throw mockError ?? URLError(.badServerResponse)
        }
        if let mockError {
            throw mockError
        }

        guard !responses.isEmpty else {
            throw URLError(.badServerResponse)
        }

        return index < responses.count ? responses[index] : responses[responses.count - 1]
    }
}
