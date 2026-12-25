import Testing
import SwiftUI
@testable import Minimalist

@MainActor
struct MainTabViewModelAuthTests {

    private func makeViewModel(
        _ cart: MockCartManager = MockCartManager(),
        guestId: String = "guest-uuid-test"
    ) -> (MainTabViewModel, MockCartManager) {
        let vm = MainTabViewModel(
            cartService: cart,
            guestIdManager: MockGuestIdManager(guestId: guestId)
        )
        return (vm, cart)
    }

    private func signedIn(uid: String = "account-uid") -> AuthState {
        .signedIn(user: UserProfile(uid: uid, email: "user@example.com"))
    }

    @Test("Should merge the guest cart and reload when signing in interactively")
    func handleAuthChange_signedOutToSignedIn_mergesThenReloads() async {
        let (vm, cart) = makeViewModel()

        await vm.handleAuthChange(from: .guest, to: signedIn())

        #expect(cart.mergeGuestCartCalls.count == 1)
        #expect(cart.mergeGuestCartCalls.first?.guestID == "guest-uuid-test")
        #expect(cart.mergeGuestCartCalls.first?.accountID == "account-uid")
        // The single stream refresh also updates cartService.items; no separate loadCartItems.
        #expect(cart.getCartItemsCallCount == 1)
        #expect(cart.loadCartItemsCallCount == 0)
    }

    @Test("Should merge the persisted guest id and leave it intact across sign-in (fix 1 regression)")
    func handleAuthChange_signedIn_mergesPersistedGuestIdWithoutClearingIt() async {
        // Real GuestIdManager over an isolated store so the persisted id is observable.
        // The old bug: signUp cleared the guest id *before* this transition ran, so the
        // merge read a freshly generated empty id and orphaned the real guest cart.
        let suiteName = "MainTabViewModelAuthTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let guestIdManager = GuestIdManager(defaults: defaults)
        let persistedGuestId = guestIdManager.currentGuestId

        let cart = MockCartManager()
        let vm = MainTabViewModel(cartService: cart, guestIdManager: guestIdManager)

        await vm.handleAuthChange(from: .guest, to: signedIn())

        // The merge must target the id persisted while the user was still a guest…
        #expect(cart.mergeGuestCartCalls.first?.guestID == persistedGuestId)
        // …and the transition must not clear or rotate it, or a later merge would run
        // against a brand-new empty guest cart.
        #expect(defaults.string(forKey: UserDefaultsKey.guestUserId.rawValue) == persistedGuestId)
    }

    @Test("Should not merge when the signed-in state comes from session restore")
    func handleAuthChange_restoringToSignedIn_doesNotMerge() async {
        let (vm, cart) = makeViewModel()

        await vm.handleAuthChange(from: .restoring, to: signedIn())

        #expect(cart.mergeGuestCartCalls.isEmpty)
        #expect(cart.getCartItemsCallCount == 1)
        #expect(cart.loadCartItemsCallCount == 0)
    }

    @Test("Should clear favorites and reload the cart under the guest identity on sign-out")
    func handleAuthChange_signedOut_clearsFavoritesAndReloads() async {
        let (vm, cart) = makeViewModel()
        vm.favoritesViewModel.favoriteListViewModel.allItems = [item, item2]

        await vm.handleAuthChange(from: signedIn(), to: .guest)

        #expect(vm.favoritesViewModel.favoriteListViewModel.allItems.isEmpty)
        #expect(cart.mergeGuestCartCalls.isEmpty)
        #expect(cart.getCartItemsCallCount == 1)
        #expect(cart.loadCartItemsCallCount == 0)
    }

    @Test("Sign-out should zero the stale cart list, selection, and badge even when the reload fails")
    func handleAuthChange_signedOut_clearsStaleCartStateOnReloadFailure() async {
        let cart = MockCartManager()
        cart.getCartItemsError = URLError(.notConnectedToInternet)
        cart.items = [item, item2]
        let (vm, _) = makeViewModel(cart)
        vm.cartViewModel.cartListViewModel.allItems = [item, item2]
        vm.cartViewModel.cartListViewModel.selectedIds = [item.id]

        await vm.handleAuthChange(from: signedIn(), to: .guest)

        // The list is only reassigned when the stream yields; a failing reload yields
        // nothing, so the stale state must be zeroed up front — otherwise the previous
        // account's cart, selection, and badge would stay on screen under the guest identity.
        #expect(vm.cartViewModel.cartListViewModel.allItems.isEmpty)
        #expect(vm.cartViewModel.cartListViewModel.selectedIds.isEmpty)
        #expect(cart.items.isEmpty)
        // The reload is still attempted under the guest identity.
        #expect(cart.getCartItemsCallCount == 1)
    }

    @Test("Should not merge but still reload on a signedOut to signedOut transition")
    func handleAuthChange_signedOutToSignedOut_noMergeStillReloads() async {
        let (vm, cart) = makeViewModel()

        await vm.handleAuthChange(from: .guest, to: .guest)

        #expect(cart.mergeGuestCartCalls.isEmpty)
        #expect(cart.getCartItemsCallCount == 1)
        #expect(cart.loadCartItemsCallCount == 0)
    }

    @Test("Should reload the account cart and warn the user when the merge fails")
    func handleAuthChange_mergeFailure_toastsAndStillReloads() async {
        let cart = MockCartManager()
        cart.mergeGuestCartError = URLError(.badServerResponse)
        let (vm, _) = makeViewModel(cart)

        let toastManager = ToastManager.shared
        await vm.handleAuthChange(from: .guest, to: signedIn())

        #expect(cart.mergeGuestCartCalls.count == 1)
        #expect(cart.getCartItemsCallCount == 1)
        // A failed merge must surface to the user instead of being swallowed.
        let toasts: [ToastItem] = [toastManager.current].compactMap { $0 } + toastManager.queue
        #expect(toasts.contains { $0.style == .error && $0.message.contains("guest cart") })
    }

    @Test("Should ignore the transient restoring state")
    func handleAuthChange_restoringTarget_doesNothing() async {
        let (vm, cart) = makeViewModel()

        await vm.handleAuthChange(from: signedIn(), to: .restoring)

        #expect(cart.mergeGuestCartCalls.isEmpty)
        #expect(cart.getCartItemsCallCount == 0)
        #expect(cart.loadCartItemsCallCount == 0)
    }

    @Test("Sign-out should pop the Favorites stack so guests see the sign-in prompt, not item details")
    func handleAuthChange_signedOut_popsFavoritesNavigation() async {
        let (vm, _) = makeViewModel()
        vm.favoritesRouter.navigate(to: FavoritesRoute.itemDetails(title: "Sofa", id: "1"))
        #expect(vm.favoritesRouter.path.isEmpty == false)

        await vm.handleAuthChange(from: signedIn(), to: .guest)

        #expect(vm.favoritesRouter.path.isEmpty)
    }

    @Test("Sign-out should pop the Cart stack so guests see the cart list, not the checkout screen")
    func handleAuthChange_signedOut_popsCartNavigation() async {
        let (vm, _) = makeViewModel()
        vm.cartRouter.navigate(to: CartRoute.itemDetails(title: "Sofa", id: "1"))
        vm.cartRouter.navigate(to: CartRoute.checkout(items: [item]))
        #expect(vm.cartRouter.path.count == 2)

        await vm.handleAuthChange(from: signedIn(), to: .guest)

        #expect(vm.cartRouter.path.isEmpty)
    }

    @Test("Sign-in should leave navigation stacks untouched")
    func handleAuthChange_signedIn_keepsNavigation() async {
        let (vm, _) = makeViewModel()
        vm.cartRouter.navigate(to: CartRoute.itemDetails(title: "Sofa", id: "1"))
        vm.favoritesRouter.navigate(to: FavoritesRoute.itemDetails(title: "Sofa", id: "1"))

        await vm.handleAuthChange(from: .guest, to: signedIn())

        #expect(vm.cartRouter.path.count == 1)
        #expect(vm.favoritesRouter.path.count == 1)
    }
}
