import Testing
import Foundation
@testable import Minimalist

struct ItemListViewModelAuthTests {

    private func makeViewModel(
        mockData: Data? = Data(),
        mockError: Error? = nil,
        favoritesMock: MockNetworkClient = MockNetworkClient(mockData: Data()),
        database: MockDatabaseManager = MockDatabaseManager()
    ) -> (ItemListViewModel, MockNetworkClient) {
        let catalogMock = MockNetworkClient(mockData: mockData, mockError: mockError)
        let catalogDataCoordinator = CatalogDataCoordinator(
            networkService: CatalogNetworkService(networkClient: catalogMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        let favoritesDataCoordinator = FavoritesDataCoordinator(
            networkService: FavoritesNetworkService(networkClient: favoritesMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        return (
            ItemListViewModel(
                categoryId: "1",
                router: CatalogRouter(),
                catalogDataCoordinator: catalogDataCoordinator,
                favoritesDataCoordinator: favoritesDataCoordinator
            ),
            catalogMock
        )
    }

    @Test("isAuthenticated returns false when override is explicitly false")
    func isAuthenticated_overrideFalse_returnsFalse() {
        let (vm, _) = makeViewModel()
        vm.isAuthenticatedOverride = false
        #expect(!vm.isAuthenticated)
    }

    @Test("isAuthenticated returns true when override is explicitly true")
    func isAuthenticated_overrideTrue_returnsTrue() {
        let (vm, _) = makeViewModel()
        vm.isAuthenticatedOverride = true
        #expect(vm.isAuthenticated)
    }

    @MainActor
    @Test("toggleFavorite does nothing when not authenticated")
    func toggleFavorite_notAuthenticated_doesNotToggle() async {
        let item = Item(
            id: "1",
            name: "Test Item",
            category: Category(id: "1", name: "Test", thumbnailUrl: nil, subCategories: []),
            subcategory: nil,
            rating: 4.0,
            isFavorited: false,
            isAddedToCart: false,
            price: 10.0,
            thumbnailUrl: "https://example.com/img.jpg"
        )
        let (vm, _) = makeViewModel()
        vm.allItems = [item]
        vm.isAuthenticatedOverride = false

        await vm.toggleFavorite(item)

        #expect(vm.allItems.first?.isFavorited == false)
    }

    @MainActor
    @Test("toggleFavorite does nothing when not authenticated (already favorited)")
    func toggleFavorite_alreadyFavorited_notAuthenticated_doesNotToggle() async {
        var item = Item(
            id: "1",
            name: "Test Item",
            category: Category(id: "1", name: "Test", thumbnailUrl: nil, subCategories: []),
            subcategory: nil,
            rating: 4.0,
            isFavorited: true,
            isAddedToCart: false,
            price: 10.0,
            thumbnailUrl: "https://example.com/img.jpg"
        )
        let (vm, _) = makeViewModel()
        vm.allItems = [item]
        vm.isAuthenticatedOverride = false

        await vm.toggleFavorite(item)

        #expect(vm.allItems.first?.isFavorited == true)
    }

    @MainActor
    @Test("toggleFavorite toggles when authenticated")
    func toggleFavorite_authenticated_togglesToFavorited() async {
        let consumer = MockAnalyticsConsumer()
        let provider = FirebaseAnalyticsProvider(consumer: consumer)
        let analyticsManager = AnalyticsManager(providers: [provider])
        let item = Item(
            id: "1",
            name: "Test Item",
            category: Category(id: "1", name: "Test", thumbnailUrl: nil, subCategories: []),
            subcategory: nil,
            rating: 4.0,
            isFavorited: false,
            isAddedToCart: false,
            price: 10.0,
            thumbnailUrl: "https://example.com/img.jpg"
        )
        let catalogMock = MockNetworkClient(mockData: Data(), mockError: nil)
        let favoritesMock = MockNetworkClient(mockData: Data())
        let database = MockDatabaseManager()
        let catalogDataCoordinator = CatalogDataCoordinator(
            networkService: CatalogNetworkService(networkClient: catalogMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )
        let favoritesDataCoordinator = FavoritesDataCoordinator(
            networkService: FavoritesNetworkService(networkClient: favoritesMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        let vm = ItemListViewModel(
            categoryId: "1",
            router: CatalogRouter(),
            catalogDataCoordinator: catalogDataCoordinator,
            favoritesDataCoordinator: favoritesDataCoordinator,
            analyticsManager: analyticsManager
        )
        vm.allItems = [item]
        vm.isAuthenticatedOverride = true

        await vm.toggleFavorite(item)

        #expect(vm.allItems.first?.isFavorited == true)
    }

    @MainActor
    @Test("toggleFavorite toggles back from favorited when authenticated")
    func toggleFavorite_authenticated_togglesBackToFavorited() async {
        let consumer = MockAnalyticsConsumer()
        let provider = FirebaseAnalyticsProvider(consumer: consumer)
        let analyticsManager = AnalyticsManager(providers: [provider])
        var item = Item(
            id: "1",
            name: "Test Item",
            category: Category(id: "1", name: "Test", thumbnailUrl: nil, subCategories: []),
            subcategory: nil,
            rating: 4.0,
            isFavorited: true,
            isAddedToCart: false,
            price: 10.0,
            thumbnailUrl: "https://example.com/img.jpg"
        )
        let catalogMock = MockNetworkClient(mockData: Data(), mockError: nil)
        let favoritesMock = MockNetworkClient(mockData: Data())
        let database = MockDatabaseManager()
        let catalogDataCoordinator = CatalogDataCoordinator(
            networkService: CatalogNetworkService(networkClient: catalogMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )
        let favoritesDataCoordinator = FavoritesDataCoordinator(
            networkService: FavoritesNetworkService(networkClient: favoritesMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        let vm = ItemListViewModel(
            categoryId: "1",
            router: CatalogRouter(),
            catalogDataCoordinator: catalogDataCoordinator,
            favoritesDataCoordinator: favoritesDataCoordinator,
            analyticsManager: analyticsManager
        )
        vm.allItems = [item]
        vm.isAuthenticatedOverride = true

        await vm.toggleFavorite(item)

        #expect(vm.allItems.first?.isFavorited == false)
    }
}
