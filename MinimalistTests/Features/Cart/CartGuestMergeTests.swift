import Foundation
import Testing
@testable import Minimalist

/// Tests for the guest→account cart merge.
struct CartGuestMergeTests {

    private let guestJSON = """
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

    private func makeCoordinator(
        client: RecordingNetworkClient,
        database: MockDatabaseManager = MockDatabaseManager()
    ) -> CartDataCoordinator {
        CartDataCoordinator(
            networkService: CartNetworkService(networkClient: client),
            storeResolver: { RealmStore(databaseManager: database) }
        )
    }

    private func cartItem(id: String) -> Item {
        Item(
            id: id,
            name: "Item \(id)",
            category: nil,
            subcategory: nil,
            rating: 4.5,
            isFavorited: false,
            isAddedToCart: true,
            price: 9.99,
            thumbnailUrl: nil
        )
    }

    // MARK: - fetchCartItems(userId:)

    @Test("Should fetch the cart of an explicit userId via the override header")
    func fetchCartItems_usesExplicitUserId() async throws {
        let client = RecordingNetworkClient(responses: [Data(guestJSON.utf8)])
        let coordinator = makeCoordinator(client: client)

        let items = try await coordinator.fetchCartItems(userId: "guest-42")

        #expect(items.map(\.id) == ["1", "2"])
        #expect(client.requests.count == 1)
        #expect(client.requests[0].httpMethod == "GET")
        #expect(client.requests[0].value(forHTTPHeaderField: "User-ID") == "guest-42")
    }

    @Test("Should convert network failures on the explicit fetch")
    func fetchCartItems_networkFailure_throwsMinimalistError() async {
        let client = RecordingNetworkClient(responses: [], mockError: URLError(.badServerResponse))
        let coordinator = makeCoordinator(client: client)

        await #expect(throws: MinimalistError.self) {
            _ = try await coordinator.fetchCartItems(userId: "guest-42")
        }
    }

    // MARK: - mergeGuestIntoAccount

    @Test("Should add every guest item to the account, then clear the guest cart")
    func mergeGuestIntoAccount_addsThenClears() async throws {
        let client = RecordingNetworkClient(responses: [Data(), Data(), Data(), Data()])
        let coordinator = makeCoordinator(client: client)

        try await coordinator.mergeGuestIntoAccount(
            guestID: "guest-1",
            accountID: "account-1",
            items: [cartItem(id: "1"), cartItem(id: "2")]
        )

        let requests = client.requests
        #expect(requests.count == 4)

        // All account adds happen before guest removals.
        #expect(requests[0].httpMethod == "POST")
        #expect(requests[0].value(forHTTPHeaderField: "User-ID") == "account-1")
        #expect(requests[1].httpMethod == "POST")
        #expect(requests[1].value(forHTTPHeaderField: "User-ID") == "account-1")

        #expect(requests[2].httpMethod == "DELETE")
        #expect(requests[2].value(forHTTPHeaderField: "User-ID") == "guest-1")
        #expect(requests[2].url?.query?.contains("id=1") == true)
        #expect(requests[3].httpMethod == "DELETE")
        #expect(requests[3].value(forHTTPHeaderField: "User-ID") == "guest-1")
        #expect(requests[3].url?.query?.contains("id=2") == true)
    }

    @Test("Should merge duplicate item ids only once")
    func mergeGuestIntoAccount_dedupesItemIds() async throws {
        let client = RecordingNetworkClient(responses: [Data(), Data()])
        let coordinator = makeCoordinator(client: client)

        try await coordinator.mergeGuestIntoAccount(
            guestID: "guest-1",
            accountID: "account-1",
            items: [cartItem(id: "1"), cartItem(id: "1")]
        )

        #expect(client.requests.count == 2)
    }

    @Test("Should make no network calls when there is nothing to merge")
    func mergeGuestIntoAccount_emptyItems_noCalls() async throws {
        let client = RecordingNetworkClient(responses: [Data()])
        let coordinator = makeCoordinator(client: client)

        try await coordinator.mergeGuestIntoAccount(guestID: "guest-1", accountID: "account-1", items: [])

        #expect(client.requests.isEmpty)
    }

    @Test("Should throw and skip guest removals when an account add fails")
    func mergeGuestIntoAccount_addFailure_guestUntouched() async {
        // First add succeeds, second fails.
        let client = RecordingNetworkClient(responses: [Data(), Data()])
        client.errorsAt = [1]
        let coordinator = makeCoordinator(client: client)

        await #expect(throws: MinimalistError.self) {
            try await coordinator.mergeGuestIntoAccount(
                guestID: "guest-1",
                accountID: "account-1",
                items: [cartItem(id: "1"), cartItem(id: "2")]
            )
        }

        let requests = client.requests
        #expect(requests.count == 2)
        #expect(requests.map(\.httpMethod) == ["POST", "POST"])
        // The guest cart must not be cleared when not every item reached the account.
        #expect(!requests.contains { $0.httpMethod == "DELETE" })
    }

    @Test("Should not throw when a guest removal fails after all items were merged")
    func mergeGuestIntoAccount_deleteFailure_isBestEffort() async throws {
        let client = RecordingNetworkClient(responses: [Data(), Data(), Data(), Data()])
        client.errorsAt = [2, 3]
        let coordinator = makeCoordinator(client: client)

        // No throw expected: the account copy is authoritative, leftovers on the guest side are harmless.
        try await coordinator.mergeGuestIntoAccount(
            guestID: "guest-1",
            accountID: "account-1",
            items: [cartItem(id: "1"), cartItem(id: "2")]
        )

        let requests = client.requests
        #expect(requests.count == 4)
        #expect(requests.filter { $0.httpMethod == "DELETE" }.count == 2)
    }

    @Test("Should mark merged items as added to cart in the local store")
    func mergeGuestIntoAccount_updatesLocalStore() async throws {
        let database = MockDatabaseManager()
        var stored = item
        stored.isAddedToCart = false
        database.objects = [stored.toRealm()]

        let client = RecordingNetworkClient(responses: [Data(), Data()])
        let coordinator = makeCoordinator(client: client, database: database)

        try await coordinator.mergeGuestIntoAccount(
            guestID: "guest-1",
            accountID: "account-1",
            items: [cartItem(id: stored.id)]
        )

        #expect(try database.get(type: RealmItem.self, id: stored.id)?.isAddedToCart == true)
    }

    @Test("Should cache merged items the catalog never cached, instead of dropping their flag")
    func mergeGuestIntoAccount_uncachedItem_insertedIntoStore() async throws {
        let database = MockDatabaseManager()
        // The catalog has cached some other item, but not "99".
        database.objects = [item.toRealm()]

        let client = RecordingNetworkClient(responses: [Data()])
        let coordinator = makeCoordinator(client: client, database: database)

        try await coordinator.mergeGuestIntoAccount(
            guestID: "guest-1",
            accountID: "account-1",
            items: [cartItem(id: "99")]
        )

        // The merged item's snapshot lands in the cache with the cart flag set, so
        // cache-first cart reads show it immediately.
        #expect(try database.get(type: RealmItem.self, id: "99")?.isAddedToCart == true)
    }

    @Test("Should preserve unrelated cached fields when flagging an already-cached item")
    func mergeGuestIntoAccount_cachedItem_keepsOtherFields() async throws {
        let database = MockDatabaseManager()
        var stored = item
        stored.isAddedToCart = false
        stored.isFavorited = true
        database.objects = [stored.toRealm()]

        let client = RecordingNetworkClient(responses: [Data()])
        let coordinator = makeCoordinator(client: client, database: databasue)

        // The guest snapshot claims isFavorited: false, but the cached row must not be clobbered.
        try await coordinator.mergeGuestIntoAccount(
            guestID: "guest-1",
            accountID: "account-1",
            items: [cartItem(id: stored.id)]
        )

        let row = try #require(try database.get(type: RealmItem.self, id: stored.id))
        #expect(row.isAddedToCart == true)
        #expect(row.isFavorited == true)
    }
}
