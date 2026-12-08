import Foundation

protocol BaseNetworkService: AnyObject {
    /// The root domain endpoint for the network calls.
    var host: String { get }
    /// An optional intermediate gateway prefix or environment path component (e.g., `/api`).
    var servicePath: String? { get }
    /// The current API system version to route against (e.g., `.v1`).
    var version: NetworkServiceVersion { get }
    /// The network transport engine used to dispatch outgoing requests.
    var networkClient: NetworkPerformer { get set }
}

extension BaseNetworkService {
    /// Dispatches a prepared network request through the configured network runner.
    /// - Parameter request: The fully configured `URLRequest` destined for the server.
    /// - Returns: Raw response `Data` returned from a successful network task execution.
    func execute(_ request: URLRequest) async throws -> Data {
        try await networkClient.execute(request: request)
    }
    
    /// Sets the `User-ID` header on the request using the provided identity provider.
    /// - Parameters:
    ///   - request: The request to modify (returned for convenience).
    ///   - userIdProvider: An optional identity provider. If nil, no User-ID header is set.
    func setupUserIdHeader(
        _ request: inout URLRequest,
        from userIdProvider: IdentityProviding?,
        userIdOverride: String? = nil
    ) -> URLRequest {
        let userId: String? = userIdProvider?.currentUserID
        let finalUserId = userIdOverride?.isEmpty == false ? userIdOverride! : userId
        if let userId = finalUserId, !userId.isEmpty {
            request.setValue(userId, forHTTPHeaderField: "User-ID")
        }
        return request
    }
}
