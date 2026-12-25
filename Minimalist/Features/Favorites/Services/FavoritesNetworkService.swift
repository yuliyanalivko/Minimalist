import Foundation

class FavoritesNetworkService: BaseNetworkService {
    var host: String = APIConfiguration.hostURL
    var version: NetworkServiceVersion = .v1
    var servicePath: String? = "/api"
    var networkClient: NetworkPerformer
    private let userIdProvider: IdentityProviding?
    
    /// Creates a service. For production, omit to use the shared identity provider.
    /// For testing, pass `nil` or a mock to avoid using real identity.
    init(
        networkClient: NetworkPerformer = URLSession.shared,
        userIdProvider: IdentityProviding? = IdentityProvider.shared
    ) {
        self.networkClient = networkClient
        self.userIdProvider = userIdProvider
    }
    
    func getFavorites() async throws -> Data {
        let url = try NetworkRequestBuilder.build(
            host: host,
            servicePath: servicePath,
            version: version,
            path: "favorites"
        )
        
        var request = URLRequest(url: url, method: .get)
        _ = setupUserIdHeader(&request, from: userIdProvider)
        
        return try await execute(request)
    }
    
    func addToFavorites(id: String) async throws {
        let url = try NetworkRequestBuilder.build(
            host: host,
            servicePath: servicePath,
            version: version,
            path: "favorites"
        )
        
        let json = try JSONSerialization.data(withJSONObject: ["id": id], options: [])
        
        var request = URLRequest(url: url, method: .post, body: json)
        _ = setupUserIdHeader(&request, from: userIdProvider)
        
        _ = try await execute(request)
    }
    
    func removeFromFavorites(id: String) async throws {
        let url = try NetworkRequestBuilder.build(
            host: host,
            servicePath: servicePath,
            version: version,
            queryItems: ["id" : id],
            path: "favorites"
        )
        
        var request = URLRequest(url: url, method: .delete)
        _ = setupUserIdHeader(&request, from: userIdProvider)
        
        _ = try await execute(request)
    }
}
