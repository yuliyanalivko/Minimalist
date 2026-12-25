import Foundation

class CatalogNetworkService: BaseNetworkService {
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

    func getCategories() async throws -> Data {
        let url = try NetworkRequestBuilder.build(
            host: host,
            servicePath: servicePath,
            version: version,
            path: "categories"
        )
        
        let request = URLRequest(url: url, method: .get)

        return try await execute(request)
    }
    
    func getItems(categoryId: String) async throws -> Data {
        let url = try NetworkRequestBuilder.build(
            host: host,
            servicePath: servicePath,
            version: version,
            queryItems: ["categories" : categoryId],
            path: "search"
        )
        
        var request = URLRequest(url: url, method: .get)
        _ = setupUserIdHeader(&request, from: userIdProvider)

        return try await execute(request)
    }
    
    func getItemDetails(id: String) async throws -> Data {
        let url = try NetworkRequestBuilder.build(
            host: host,
            servicePath: servicePath,
            version: version,
            queryItems: ["id" : id],
            path: "item/details"
        )
        
        var request = URLRequest(url: url, method: .get)
        _ = setupUserIdHeader(&request, from: userIdProvider)

        return try await execute(request)
    }
}
