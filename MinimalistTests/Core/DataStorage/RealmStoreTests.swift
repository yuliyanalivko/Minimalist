import Foundation
import Testing
@testable import Minimalist

struct RealmStoreTests {
    
    private func makeStore(
        database: MockDatabaseManager = MockDatabaseManager()
    ) -> RealmStore {
        RealmStore(databaseManager: database)
    }
    
    @Test("Should save and get categories")
    func saveAndGetCategories() throws {
        let store = makeStore()
        
        try store.save([category])
        let result = try store.getCategories()
        
        #expect(result == [category])
    }
    
    @Test("Should save and get items")
    func saveAndGetItems() throws {
        let store = makeStore()
        
        try store.save([item])
        let result = try store.getItems()
        
        #expect(result == [item])
    }
    
    @Test("Should save and get item details by id")
    func saveAndGetItemDetails() throws {
        let store = makeStore()
        
        try store.save(itemDetails)
        let result = try store.getItemDetails(id: "1")
        
        #expect(result == itemDetails)
    }
    
    @Test("Should return nil when item details are missing")
    func getItemDetails_missing_returnsNil() throws {
        let store = makeStore()
        
        let result = try store.getItemDetails(id: "missing")
        
        #expect(result == nil)
    }
    
    @Test("Should propagate get errors")
    func getCategories_propagatesError() {
        let database = MockDatabaseManager()
        database.getError = URLError(.badServerResponse)
        let store = RealmStore(databaseManager: database)
        
        #expect(throws: URLError.self) {
            try store.getCategories()
        }
    }
    
    @Test("Should return only favorited items")
    func getFavorites_returnsFavoritedItems() throws {
        var favorited = item
        favorited.isFavorited = true
        let unfavorited = Item(
            id: "2",
            name: "Chair",
            category: item.category,
            subcategory: nil,
            rating: 3,
            isFavorited: false,
            isAddedToCart: false,
            price: 49.99,
            thumbnailUrl: nil
        )
        let store = makeStore()
        
        try store.save([favorited, unfavorited])
        
        #expect(try store.getFavorites() == [favorited])
    }
    
    @Test("Should update favorited status on item and details")
    func setFavorited_updatesItemAndDetails() throws {
        let store = makeStore()
        
        try store.save([item])
        try store.save(itemDetails)
        try store.setFavorited(id: "1", isFavorited: true)
        
        #expect(try store.getItems().first?.isFavorited == true)
        #expect(try store.getItemDetails(id: "1")?.isFavorited == true)
        #expect(try store.getFavorites().first?.id == "1")
    }
    
    @Test("Should return only items added to cart")
    func getCartItems_returnsCartItems() throws {
        var addedToCart = item
        addedToCart.isAddedToCart = true
        let notAddedToCart = Item(
            id: "2",
            name: "Chair",
            category: item.category,
            subcategory: nil,
            rating: 3,
            isFavorited: false,
            isAddedToCart: false,
            price: 49.99,
            thumbnailUrl: nil
        )
        let store = makeStore()
        
        try store.save([addedToCart, notAddedToCart])
        
        #expect(try store.getCartItems() == [addedToCart])
    }
    
    @Test("Should update cart status on item and details")
    func setAddedToCart_updatesItemAndDetails() throws {
        let store = makeStore()
        
        try store.save([item])
        try store.save(itemDetails)
        try store.setAddedToCart(id: "1", isAddedToCart: true)
        
        #expect(try store.getItems().first?.isAddedToCart == true)
        #expect(try store.getItemDetails(id: "1")?.isAddedToCart == true)
        #expect(try store.getCartItems().first?.id == "1")
    }
    
    @Test("Should not throw when updating a missing item")
    func setFavorited_missingItem_doesNotThrow() throws {
        let store = makeStore()
        
        try store.setFavorited(id: "missing", isFavorited: true)
        try store.setAddedToCart(id: "missing", isAddedToCart: true)
    }
    
    // MARK: - clearUserSpecificData
    
    @Test("Should reset favorited and cart flags on all items")
    func clearUserSpecificData_resetsFlags() throws {
        let store = makeStore()
        
        var item1 = item
        item1.isFavorited = true
        item1.isAddedToCart = true
        
        try store.save([item1])
        try store.save(itemDetails)
        try store.clearUserSpecificData()
        
        let items = try store.getItems()
        #expect(items.first?.isFavorited == false)
        #expect(items.first?.isAddedToCart == false)
        #expect(try store.getFavorites().isEmpty)
        #expect(try store.getCartItems().isEmpty)
    }
    
    @Test("Should preserve catalog data when clearing user-specific data")
    func clearUserSpecificData_preservesCatalog() throws {
        let store = makeStore()
        
        try store.save([category])
        try store.save([item])
        try store.clearUserSpecificData()
        
        #expect(try store.getCategories() == [category])
        let items = try store.getItems()
        #expect(items.first?.name == item.name)
        #expect(items.first?.price == item.price)
        #expect(items.first?.rating == item.rating)
    }
    
    @Test("Should not throw when store is empty")
    func clearUserSpecificData_emptyStore_doesNotThrow() throws {
        let store = makeStore()
        
        try #require(store.clearUserSpecificData() == ())
    }
}
