import Foundation
@testable import Minimalist

final class MockCartManager: CartManaging {
    var items: [Item]
    
    var itemCount: Int {
        items.count
    }
    
    /// Recorded guest→account merge calls .
    private(set) var mergeGuestCartCalls: [(guestID: String, accountID: String)] = []
    var mergeGuestCartError: Error?
    private(set) var loadCartItemsCallCount = 0
    private(set) var getCartItemsCallCount = 0
    /// When set, `getCartItems()` finishes with this error and yields nothing —
    /// simulates a failed reload (offline / rejecting backend).
    var getCartItemsError: Error?
    
    init(items: [Item] = []) {
        self.items = items
    }
    
    func loadCartItems() {
        loadCartItemsCallCount += 1
    }
    
    func getCartItems() -> AsyncThrowingStream<[Item], any Error> {
        getCartItemsCallCount += 1
        let (stream, continuation) = AsyncThrowingStream<[Item], any Error>.makeStream()
        
        if let getCartItemsError {
            continuation.finish(throwing: getCartItemsError)
            return stream
        }
        
        continuation.yield([item, item2])
        
        continuation.finish()
        
        return stream
    }
    
    func addToCart(id: String) async throws {}

    func removeFromCart(id: String) async throws {}

    func clearItems() {
        items = []
    }
    
    func mergeGuestCart(guestID: String, accountID: String) async throws {
        mergeGuestCartCalls.append((guestID, accountID))
        if let mergeGuestCartError {
            throw mergeGuestCartError
        }
    }
}
