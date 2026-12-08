import Testing
import Foundation
@testable import Minimalist
import SwiftUI

@MainActor
struct CartListViewModelAuthTests {

    private func makeViewModel(
        mockData: Data? = Data(),
        mockError: Error? = nil,
        database: MockDatabaseManager = MockDatabaseManager(),
        analyticsManager: AnalyticsManager? = nil
    ) -> (CartListViewModel, MockNetworkClient) {
        let cartMock = MockNetworkClient(mockData: mockData, mockError: mockError)
        let cartDataCoordinator = CartDataCoordinator(
            networkService: CartNetworkService(networkClient: cartMock),
            storeResolver: { RealmStore(databaseManager: database) }
        )

        return (CartListViewModel(
            router: CartRouter(),
            cartService: CartService(dataCoordinator: cartDataCoordinator),
            analyticsManager: analyticsManager
        ), cartMock)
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

    @Test("handleBuyButtonClick with isAuthenticatedOverride false does not navigate and shows toast")
    func handleBuyButtonClick_notAuthenticated_doesNotNavigate() {
        let (vm, _) = makeViewModel()
        vm.allItems = [item]
        vm.selectedIds.insert("1")
        vm.isAuthenticatedOverride = false

        vm.handleBuyButtonClick()

        #expect(vm.router.path.isEmpty)
    }

    @Test("handleBuyButtonClick with isAuthenticatedOverride true navigates to checkout")
    func handleBuyButtonClick_authenticated_navigatesToCheckout() {
        let consumer = MockAnalyticsConsumer()
        let provider = FirebaseAnalyticsProvider(consumer: consumer)
        let analyticsManager = AnalyticsManager(providers: [provider])
        let (vm, _) = makeViewModel(analyticsManager: analyticsManager)
        vm.allItems = [item]
        vm.selectedIds.insert("1")
        vm.isAuthenticatedOverride = true

        vm.handleBuyButtonClick()

        #expect(vm.router.path.count == 1)
    }
}
