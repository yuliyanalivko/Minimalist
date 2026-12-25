import Foundation

protocol CartManaging {
    var items: [Item] { get }
    var itemCount: Int { get }
    
    func loadCartItems() async
    func getCartItems() -> AsyncThrowingStream<[Item], Error>
    func addToCart(id: String) async throws
    func removeFromCart(id: String) async throws
    
    /// Merges a guest's cart into the account cart for the given identities.
    /// Default no-op lets lightweight conformers (e.g. test doubles) opt out.
    /// - Parameters:
    ///   - guestID: The guest identity whose cart should be drained.
    ///   - accountID: The signed-in account identity receiving the items.
    func mergeGuestCart(guestID: String, accountID: String) async throws

    /// Clears the in-memory items (and the badge count derived from them).
    /// Default no-op lets lightweight conformers opt out. Invoked on the transition to
    /// guest so a failed cart reload cannot leave the previous identity's cart on screen.
    func clearItems()
}

extension CartManaging {
    func mergeGuestCart(guestID: String, accountID: String) async throws {}
    func clearItems() {}
}

@Observable
final class CartService: CartManaging {
    var itemCount: Int {
        items.count
    }
    
    private(set) var items: [Item] = []
    
    private let dataCoordinator: CartDataCoordinator
    
    init(dataCoordinator: CartDataCoordinator = CartDataCoordinator()) {
        self.dataCoordinator = dataCoordinator
    }
    
    func loadCartItems() async {
        do {
            for try await _ in getCartItems() {}
        } catch {}
    }
    
    func getCartItems() -> AsyncThrowingStream<[Item], Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    for try await fetchedItems in dataCoordinator.getCartItems() {
                        items = fetchedItems
                        continuation.yield(fetchedItems)
                    }
                    
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
    
    func addToCart(id: String) async throws {
        try await dataCoordinator.addToCart(id: id)
        await loadCartItems()
    }
    
    func removeFromCart(id: String) async throws {
        try await dataCoordinator.removeFromCart(id: id)
        items.removeAll { $0.id == id }
    }

    func clearItems() {
        items = []
    }
    
    /// Merges the guest cart (fetched under `guestID`) into the account cart (`accountID`).
    ///
    /// Does *not* reload the cart afterwards — the account cart can be huge and the caller
    /// refreshes the in-memory items and the UI exactly once. Callers that
    /// need refreshed items must trigger the reload themselves.
    func mergeGuestCart(guestID: String, accountID: String) async throws {
        let guestItems = try await dataCoordinator.fetchCartItems(userId: guestID)
        
        guard !guestItems.isEmpty else {
            return
        }
        
        try await dataCoordinator.mergeGuestIntoAccount(
            guestID: guestID,
            accountID: accountID,
            items: guestItems
        )
    }
}
