import Foundation

@Observable
final class CartDataCoordinator: BaseDataCoordinator {
    private let networkService: CartNetworkService
    
    private let storeResolver: () -> CartStoring
    
    private var store: CartStoring {
        storeResolver()
    }
    
    init(
        networkService: CartNetworkService = CartNetworkService(),
        storeResolver: @escaping () -> CartStoring = { StoreFactory.makeStore() }
    ) {
        self.networkService = networkService
        self.storeResolver = storeResolver
    }

    func getCartItems() -> AsyncThrowingStream<[Item], Error> {
        AsyncThrowingStream { continuation in
            Task {
                if let cached = try? store.getCartItems(), !cached.isEmpty {
                    continuation.yield(cached)
                }
                
                do {
                    let data = try await networkService.getCartItems()
                    let items = try JSONDecoder().decode([Item].self, from: data)
                        .sorted(by: \.name)
                    
                    try store.save(items)
                    
                    continuation.yield(items)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: convert(error: error))
                }
            }
        }
    }
    
    func addToCart(id: String) async throws {
        do {
            try await networkService.addToCart(id: id)
            try store.setAddedToCart(id: id, isAddedToCart: true)
        } catch {
            throw convert(error: error)
        }
    }
    
    func removeFromCart(id: String) async throws {
        do {
            try await networkService.removeFromCart(id: id)
            try store.setAddedToCart(id: id, isAddedToCart: false)
        } catch {
            throw convert(error: error)
        }
    }
    
    /// Fetches the cart of an explicit `userId`, regardless of the currently active identity.
    /// - Parameter userId: The user whose cart should be fetched.
    /// - Returns: The decoded cart items, sorted by name.
    func fetchCartItems(userId: String) async throws -> [Item] {
        do {
            let data = try await networkService.getCartItems(userId: userId)
            return try JSONDecoder().decode([Item].self, from: data)
                .sorted(by: \.name)
        } catch {
            throw convert(error: error)
        }
    }
    
    /// Merges a guest's cart into a signed-in account's cart using the existing endpoints.
    ///
    /// For each guest item (deduped by `Item.id`): POST to the account cart, then DELETE from the
    /// guest cart. Adds are fail-fast so the guest cart is only cleared once every item exists in
    /// the account cart; removals are best-effort because the account copy is already authoritative.
    /// On success the local cache flags are updated so the UI matches while the account cart reloads:
    /// already-cached rows are flagged, and merged items the catalog never cached are inserted
    /// from the fetched guest snapshots.
    ///
    /// - Parameters:
    ///   - guestID: The guest identity whose cart is being drained.
    ///   - accountID: The signed-in account identity receiving the items.
    ///   - items: The guest's cart items to merge.
    func mergeGuestIntoAccount(guestID: String, accountID: String, items: [Item]) async throws {
        var seenIds = Set<String>()
        let uniqueItems = items.filter { seenIds.insert($0.id).inserted }
        let ids = uniqueItems.map(\.id)
        
        guard !ids.isEmpty else {
            return
        }
        
        for id in ids {
            do {
                try await networkService.addToCart(id: id, userId: accountID)
            } catch {
                throw convert(error: error)
            }
        }
        
        for id in ids {
            try? await networkService.removeFromCart(id: id, userId: guestID)
        }
        
        try? store.update(uniqueItems.map { CartFlagUpdate(item: $0, isAddedToCart: true) })
    }
}
