import Testing
import Foundation
@testable import Minimalist

struct ItemDetailsViewModelAuthTests {

    private func makeViewModel(
        mockData: Data? = Data(),
        mockError: Error? = nil,
        favoritesMock: MockNetworkClient = MockNetworkClient(mockData: Data()),
        cartMockClient: MockNetworkClient = MockNetworkClient(mockData: Data()),
        database: MockDatabaseManager = MockDatabaseManager(),
        analyticsManager: AnalyticsManager? = nil
    ) -> (ItemDetailsViewModel, ItemDetails) {
        let itemDetails = ItemDetails(
            id: "1",
            name: "Test Item",
            category: Category(id: "1", name: "Test", thumbnailUrl: nil, subCategories: []),
            subCategory: nil,
            description: "Desc",
            rating: 4.0,
            isFavorited: false,
            isAddedToCart: false,
            price: 10.0,
            thumbnails: ["https://example.com/img.jpg"],
            reviews: []
        )

        let catalogMock = MockNetworkClient(mockData: mockData, mockError: mockError)
        let catalogDataCoordinator = CatalogDataCoordinator(
            networkService: CatalogNetworkService(networkClient: catalogMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        let favoritesDataCoordinator = FavoritesDataCoordinator(
            networkService: FavoritesNetworkService(networkClient: favoritesMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        let cartDataCoordinator = CartDataCoordinator(
            networkService: CartNetworkService(networkClient: cartMockClient),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        let vm = ItemDetailsViewModel(
            id: "1",
            catalogDataCoordinator: catalogDataCoordinator,
            favoritesDataCoordinator: favoritesDataCoordinator,
            cartService: CartService(dataCoordinator: cartDataCoordinator),
            analyticsManager: analyticsManager
        )

        return (vm, itemDetails)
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
        let (vm, itemDetails) = makeViewModel()
        vm.itemDetails = itemDetails
        vm.isAuthenticatedOverride = false

        await vm.toggleFavorite()

        #expect(vm.itemDetails?.isFavorited == false)
    }

    @MainActor
    @Test("toggleFavorite does nothing when not authenticated (already favorited)")
    func toggleFavorite_alreadyFavorited_notAuthenticated_doesNotToggle() async {
        let (vm, _) = makeViewModel()
        var itemDetails = ItemDetails(
            id: "1",
            name: "Test Item",
            category: Category(id: "1", name: "Test", thumbnailUrl: nil, subCategories: []),
            subCategory: nil,
            description: "Desc",
            rating: 4.0,
            isFavorited: true,
            isAddedToCart: false,
            price: 10.0,
            thumbnails: ["https://example.com/img.jpg"],
            reviews: []
        )
        vm.itemDetails = itemDetails
        vm.isAuthenticatedOverride = false

        await vm.toggleFavorite()

        #expect(vm.itemDetails?.isFavorited == true)
    }

    @MainActor
    @Test("toggleFavorite toggles to favorited when authenticated")
    func toggleFavorite_authenticated_togglesToFavorited() async {
        let consumer = MockAnalyticsConsumer()
        let provider = FirebaseAnalyticsProvider(consumer: consumer)
        let analyticsManager = AnalyticsManager(providers: [provider])
        let (vm, itemDetails) = makeViewModel(analyticsManager: analyticsManager)
        vm.itemDetails = itemDetails
        vm.isAuthenticatedOverride = true

        await vm.toggleFavorite()

        #expect(vm.itemDetails?.isFavorited == true)
    }

    @MainActor
    @Test("toggleFavorite toggles back from favorited when authenticated")
    func toggleFavorite_authenticated_togglesBackToUnfavorited() async {
        let consumer = MockAnalyticsConsumer()
        let provider = FirebaseAnalyticsProvider(consumer: consumer)
        let analyticsManager = AnalyticsManager(providers: [provider])
        var itemDetails = ItemDetails(
            id: "1",
            name: "Test Item",
            category: Category(id: "1", name: "Test", thumbnailUrl: nil, subCategories: []),
            subCategory: nil,
            description: "Desc",
            rating: 4.0,
            isFavorited: true,
            isAddedToCart: false,
            price: 10.0,
            thumbnails: ["https://example.com/img.jpg"],
            reviews: []
        )
        let (vm, _) = makeViewModel(analyticsManager: analyticsManager)
        vm.itemDetails = itemDetails
        vm.isAuthenticatedOverride = true

        await vm.toggleFavorite()

        #expect(vm.itemDetails?.isFavorited == false)
    }

    @MainActor
    @Test("toggleFavorite without itemDetails does nothing even when authenticated")
    func toggleFavorite_noItemDetails_doesNotCrash() async {
        let consumer = MockAnalyticsConsumer()
        let provider = FirebaseAnalyticsProvider(consumer: consumer)
        let analyticsManager = AnalyticsManager(providers: [provider])
        let (vm, _) = makeViewModel(analyticsManager: analyticsManager)
        vm.isAuthenticatedOverride = true

        await vm.toggleFavorite()

        #expect(vm.itemDetails == nil)
    }
}
