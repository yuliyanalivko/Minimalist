/// A single `isAddedToCart` flag change paired with the item's latest snapshot.
///
/// The snapshot lets stores that can persist new rows (both production stores) cache items
/// the catalog has never seen, instead of silently dropping their flag update.
/// - Note: `item.isAddedToCart` is ignored; `isAddedToCart` carries the value to apply.
struct CartFlagUpdate {
    let item: Item
    let isAddedToCart: Bool
}

protocol CartStoring {
    func getCartItems() throws -> [Item]
    func save(_ items: [Item]) throws
    func setAddedToCart(id: String, isAddedToCart: Bool) throws

    /// Applies a batch of flag updates. Stores that can persist new rows should override
    /// (updating cached rows and inserting snapshots for uncached items); the default only
    /// updates items already in the cache.
    /// - Parameter updates: The flag changes to apply, each paired with its item snapshot.
    func update(_ updates: [CartFlagUpdate]) throws
}

extension CartStoring {
    func update(_ updates: [CartFlagUpdate]) throws {
        for update in updates {
            try setAddedToCart(id: update.item.id, isAddedToCart: update.isAddedToCart)
        }
    }
}
