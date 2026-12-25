import Foundation

class OrderNetworkService: BaseNetworkService {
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

    func createOrder(order: OrderRequest) async throws {
        let url = try NetworkRequestBuilder.build(
            host: host,
            servicePath: servicePath,
            version: version,
            path: "order"
        )
        
        let json = try JSONEncoder().encode(order)

        var request = URLRequest(url: url, method: .post, body: json)
        _ = setupUserIdHeader(&request, from: userIdProvider)
        
        _ = try await execute(request)
    }
}
