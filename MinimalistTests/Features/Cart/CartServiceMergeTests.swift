import Foundation
import Testing
@testable import Minimalist

struct CartServiceMergeTests {

    private let twoItemsJSON = """
    [
      {
        "id": "1",
        "name": "Item One",
        "category": null,
        "subcategory": null,
        "rating": 2.5,
        "isFavorited": false,
        "isAddedToCart": true,
        "price": 10.50,
        "thumbnailUrl": null
      },
      {
        "id": "2",
        "name": "Item Two",
        "category": null,
        "subcategory": null,
        "rating": 5.5,
        "isFavorited": false,
        "isAddedToCart": true,
        "price": 20.50,
        "thumbnailUrl": null
      }
    ]
    """

    private func makeService(
        client: RecordingNetworkClient,
        identityProvider: IdentityProviding? = nil
    ) -> CartService {
        CartService(
            dataCoordinator: CartDataCoordinator(
                networkService: CartNetworkService(
                    networkClient: client,
                    userIdProvider: identityProvider
                ),
                storeResolver: { RealmStore(databaseManager: MockDatabaseManager()) }
            )
        )
    }

    @Test("Should fetch guest cart, merge into account, then clear the guest cart")
    func mergeGuestCart_fullFlow() async throws {
        // The service does not reload the account cart itself — the caller refreshes once.
        // Call order: guest GET → 2 account POSTs → 2 guest DELETEs.
        let client = RecordingNetworkClient(responses: [
            Data(twoItemsJSON.utf8),   // GET guest cart
            Data(), Data(),            // POST account
            Data(), Data(),            // DELETE guest
        ])
        let service = makeService(client: client)

        try await service.mergeGuestCart(guestID: "guest-1", accountID: "account-1")

        let requests = client.requests
        #expect(requests.count == 5)

        #expect(requests[0].httpMethod == "GET")
        #expect(requests[0].value(forHTTPHeaderField: "User-ID") == "guest-1")

        #expect(requests[1].httpMethod == "POST")
        #expect(requests[1].value(forHTTPHeaderField: "User-ID") == "account-1")
        #expect(requests[2].httpMethod == "POST")
        #expect(requests[2].value(forHTTPHeaderField: "User-ID") == "account-1")

        #expect(requests[3].httpMethod == "DELETE")
        #expect(requests[3].value(forHTTPHeaderField: "User-ID") == "guest-1")
        #expect(requests[4].httpMethod == "DELETE")
        #expect(requests[4].value(forHTTPHeaderField: "User-ID") == "guest-1")
    }

    @Test("The single account-cart reload the caller performs carries the active identity header")
    func mergeGuestCart_callerReload_usesActiveIdentityHeader() async throws {
        // After merging, handleAuthChange refreshes via CartService.getCartItems(). With the
        // account identity injected, that account GET — the only cart request after the merge —
        // must carry the account's User-ID, not the guest's.
        let client = RecordingNetworkClient(responses: [
            Data(twoItemsJSON.utf8),   // GET guest cart
            Data(), Data(),            // POST account
            Data(), Data(),            // DELETE guest
            Data(twoItemsJSON.utf8),   // GET account cart (the caller's single reload)
        ])
        let service = makeService(client: client, identityProvider: MockIdentityProvider(userID: "account-1"))

        try await service.mergeGuestCart(guestID: "guest-1", accountID: "account-1")
        await service.loadCartItems()

        let requests = client.requests
        #expect(requests.count == 6)
        #expect(requests[5].httpMethod == "GET")
        #expect(requests[5].url?.path == "/api/v1/cart")
        #expect(requests[5].value(forHTTPHeaderField: "User-ID") == "account-1")

        #expect(service.items.map(\.id) == ["1", "2"])
        #expect(service.itemCount == 2)
    }

    @Test("Should skip merge calls when the guest cart is empty")
    func mergeGuestCart_emptyGuestCart() async throws {
        let client = RecordingNetworkClient(responses: [
            Data("[]".utf8),           // GET guest cart → empty
        ])
        let service = makeService(client: client)

        try await service.mergeGuestCart(guestID: "guest-1", accountID: "account-1")

        let requests = client.requests
        #expect(requests.count == 1)
        #expect(requests[0].httpMethod == "GET")
        #expect(requests[0].value(forHTTPHeaderField: "User-ID") == "guest-1")
    }

    @Test("Should throw when fetching the guest cart fails")
    func mergeGuestCart_guestFetchFailure_throws() async {
        let client = RecordingNetworkClient(responses: [], mockError: URLError(.badServerResponse))
        let service = makeService(client: client)

        await #expect(throws: MinimalistError.self) {
            try await service.mergeGuestCart(guestID: "guest-1", accountID: "account-1")
        }
    }

    @Test("Should keep in-memory items unchanged when an account add fails mid-merge")
    func mergeGuestCart_addFailure_keepsItems() async throws {
        let guestJSON = """
        [
          {
            "id": "3",
            "name": "Tangvald",
            "category": null,
            "subcategory": null,
            "rating": 3.5,
            "isFavorited": false,
            "isAddedToCart": true,
            "price": 30.50,
            "thumbnailUrl": null
          }
        ]
        """
        // Call 0 loads an initial account cart so items are non-empty.
        let client = RecordingNetworkClient(responses: [
            Data(twoItemsJSON.utf8),  // loadCartItems GET
            Data(guestJSON.utf8),     // GET guest cart
            Data(),                   // POST account (will fail)
        ])
        let service = makeService(client: client)
        await service.loadCartItems()
        #expect(service.itemCount == 2)

        client.errorsAt = [2]  // the first account POST during the merge fails
        await #expect(throws: MinimalistError.self) {
            try await service.mergeGuestCart(guestID: "guest-1", accountID: "account-1")
        }

        // Nothing after the failure runs; the failure surfaces instead of being swallowed.
        #expect(service.itemCount == 2)
        #expect(client.requests.count == 3)
    }

    @Test("MockCartManager default merge satisfies CartManaging without extra work")
    func protocolDefaultMerge_noOpCompiles() async throws {
        let mock = MockCartManager(items: [item])
        try await mock.mergeGuestCart(guestID: "g", accountID: "a")
        // The mock overrides the protocol default; the default exists for other conformers.
        #expect(mock.mergeGuestCartCalls.count == 1)
    }
}
