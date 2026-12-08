import SwiftData
import Foundation

final class SwiftDataCatalogStore: CacheStoring {
    private let databaseManager: DatabaseManaging
    
    init(container: ModelContainer) {
        self.databaseManager = SwiftDataDatabaseManager(container: container)
    }
    
    /// Fetches all stored categories from the SwiftData database and maps them to domain models.
    /// - Returns: An array of `Category` domain objects.
    func getCategories() throws -> [Category] {
        let entities = try databaseManager.get(type: SwiftDataCategory.self, sort: .name)
        
        return entities.map { Category(from: $0) }
    }
    
    /// Converts an array of category domain models to SwiftData persistent models and saves them to the database.
    /// - Parameter categories: An array of `Category` domain objects.
    func save(_ categories: [Category]) throws {
        try databaseManager.save(categories.map { $0.toSwiftData() })
    }
    
    /// Fetches all stored items from the SwiftData database and maps them to domain models.
    /// - Returns: An array of `Item` domain objects.
    func getItems() throws -> [Item] {
        let entities = try databaseManager.get(type: SwiftDataItem.self, sort: .name)
        
        return entities.map { Item(from: $0) }
    }
    
    /// Converts an array of item domain models to SwiftData persistent models and saves them to the database.
    /// - Parameter items: An array of `Item` domain objects.
    func save(_ items: [Item]) throws {
        try databaseManager.save(items.map { $0.toSwiftData() })
    }
    
    /// Fetches item details for a specific unique identifier from the SwiftData database and maps the result to a domain model.
    /// - Parameter id: The unique identifier matching the requested item details.
    /// - Returns: An `ItemDetails` domain object if found in SwiftData and mapped successfully; otherwise, `nil`.
    func getItemDetails(id: String) throws -> ItemDetails? {
        guard let entity = try databaseManager.get(type: SwiftDataItemDetails.self, id: id) else {
            return nil
        }
        
        return ItemDetails(from: entity)
    }
    
    /// Converts an item details domain model to a SwiftData persistent model and saves it to the database.
    /// - Parameter itemDetails: The `ItemDetails` domain object.
    func save(_ itemDetails: ItemDetails) throws {
        try databaseManager.save(itemDetails.toSwiftData())
    }
    
    /// Fetches stored favorite items from the SwiftData database and maps them to domain models.
    /// - Returns: An array of `Item` domain objects marked as favorited.
    func getFavorites() throws -> [Item] {
        let entities = try databaseManager.get(type: SwiftDataItem.self, sort: .name)
            .filter(\.isFavorited)
        
        return entities.map { Item(from: $0) }
    }
    
    /// Updates the favorited status of a specific item and its details, when cached, in the database.
    /// - Parameters:
    ///   - id: The unique identifier of the item to update.
    ///   - isFavorited:  Boolean value indicating whether the item should be marked as favorited or not
    func setFavorited(id: String, isFavorited: Bool) throws {
        try databaseManager.update(type: SwiftDataItem.self, id: id) { item in
            item.isFavorited = isFavorited
        }
        
        try databaseManager.update(type: SwiftDataItemDetails.self, id: id) { details in
            details.isFavorited = isFavorited
        }
    }
    
    /// Updates the cart status of a specific item in the database.
    /// - Parameters:
    ///   - id: The unique identifier of the `SwiftDataItem` to update.
    ///   - isAddedToCart: Boolean value indicating whether the item should be marked as added to cart or not.
    func setAddedToCart(id: String, isAddedToCart: Bool) throws {
        try databaseManager.update(type: SwiftDataItem.self, id: id) { item in
            item.isAddedToCart = isAddedToCart
        }
        
        try databaseManager.update(type: SwiftDataItemDetails.self, id: id) { details in
            details.isAddedToCart = isAddedToCart
        }
    }
    
    /// Applies a batch of cart-flag updates.
    ///
    /// Cached rows get only their flag changed (never the rest of the row, so unrelated
    /// cached state like `isFavorited` survives). Items the catalog has never cached are
    /// inserted as snapshots — otherwise a merged item's flag would be silently dropped
    /// until the catalog happened to cache it.
    /// - Parameter updates: The flag changes to apply, each paired with its item snapshot.
    func update(_ updates: [CartFlagUpdate]) throws {
        for update in updates {
            let cached: SwiftDataItem? = try databaseManager.get(type: SwiftDataItem.self, id: update.item.id)
            
            if cached != nil {
                try databaseManager.update(type: SwiftDataItem.self, id: update.item.id) { item in
                    item.isAddedToCart = update.isAddedToCart
                }
            } else {
                let entity = update.item.toSwiftData()
                entity.isAddedToCart = update.isAddedToCart
                try databaseManager.save(entity)
            }
            
            // Details rows are richer than item snapshots; only flag them when already cached.
            try databaseManager.update(type: SwiftDataItemDetails.self, id: update.item.id) { details in
                details.isAddedToCart = update.isAddedToCart
            }
        }
    }
    
    /// Fetches stored cart items from the SwiftData database and maps them to domain models.
    /// - Returns: An array of `Item` domain objects marked as added to cart.
    func getCartItems() throws -> [Item] {
        let entities = try databaseManager.get(type: SwiftDataItem.self, sort: .name)
            .filter(\.isAddedToCart)
        
        return entities.map { Item(from: $0) }
    }
    
    /// Resets per-user flags on all cached items and details rows.
    ///
    /// Preserves catalog data (categories, item metadata); only clears `isFavorited`
    /// and `isAddedToCart` flags so favorites and cart state do not leak between accounts.
    func clearUserSpecificData() throws {
        let items = try databaseManager.get(type: SwiftDataItem.self, sort: .name)
        for item in items {
            try databaseManager.update(type: SwiftDataItem.self, id: item.entityId) { i in
                i.isFavorited = false
                i.isAddedToCart = false
            }
        }
        
        let details = try databaseManager.get(type: SwiftDataItemDetails.self, sort: .name)
        for detail in details {
            try databaseManager.update(type: SwiftDataItemDetails.self, id: detail.entityId) { d in
                d.isFavorited = false
                d.isAddedToCart = false
            }
        }
    }

}
