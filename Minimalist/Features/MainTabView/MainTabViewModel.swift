import SwiftUI
import Combine

@Observable
class MainTabViewModel: BaseViewModel, TabBarDataModel {
    enum Tab: String, CaseIterable {
        case catalog
        case favorites
        case cart
        case settings
        
        var title: String {
            rawValue.capitalized
        }
        
        var icon: String {
            switch self {
            case .catalog:
                return "square.grid.2x2.fill"
            case .favorites:
                return "heart.fill"
            case .cart:
                return "basket.fill"
            case .settings:
                return "gearshape.fill"
            }
        }
    }
    let catalogRouter = CatalogRouter()
    let favoritesRouter = FavoritesRouter()
    let cartRouter = CartRouter()
    let settingsRouter = SettingsRouter()

    var catalogViewModel: CatalogViewModel
    var favoritesViewModel: FavoritesViewModel
    var cartViewModel: CartViewModel
    var settingsViewModel: SettingsViewModel

    var isKeyboardVisible = false

    var keyboardPublisher: AnyPublisher<Bool, Never> {
        Publishers.Merge(
            NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification).map { _ in true },
            NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification).map { _ in false }
        ).eraseToAnyPublisher()
    }
    
    var items: [SelectableListItemRepresentable] {
        Tab.allCases.map { tab in
            SelectableListItem(
                title: tab.title,
                icon: tab.icon,
                highlightedColor: Color.AppColor.primary,
                inactiveColor: Color.AppColor.textSecondary,
                badgeText: badgeText(for: tab)
            )
        }
    }
    
    var selectedItem: SelectableListItemRepresentable? {
        item(at: selectedItemIndex)
    }
    
    private(set) var showRoundedTabBar: Bool
    private(set) var selectedItemIndex: Int = 0
    private let cartService: CartManaging
    private let guestIdManager: GuestIdManaging
    private(set) var notificationId: String?
    private let isAuthenticated: () -> Bool
    
    init(
        cartService: CartManaging = CartService(),
        guestIdManager: GuestIdManaging = GuestIdManager(),
        isAuthenticated: @escaping () -> Bool = { AppConfigurationManager.shared.authManager.isAuthenticated }
    ) {
        showRoundedTabBar = AppConfigurationManager.shared.remoteConfigManager.isRoundTabBarEnabled
        catalogViewModel = CatalogViewModel(router: catalogRouter, cartService: cartService)
        favoritesViewModel = FavoritesViewModel(router: favoritesRouter, cartService: cartService)
        cartViewModel = CartViewModel(router: cartRouter, cartService: cartService)
        settingsViewModel = SettingsViewModel(router: settingsRouter)
        self.cartService = cartService
        self.guestIdManager = guestIdManager
        self.isAuthenticated = isAuthenticated
        
        super.init()
    }
    
    func select(_ index: Int) {
        selectedItemIndex = index
    }
    
    func loadCartItems() async {
        await cartService.loadCartItems()
    }
    
    /// Reacts to an authentication state transition
    ///
    /// - guest → signedIn (interactive login, not session restore): merge the persisted
    ///   guest cart into the account cart. A failed merge surfaces as a toast
    ///   but never aborts the subsequent account reload.
    /// - → guest: drop cached favorites (guests have no favorites), zero the cart's
    ///   in-memory list / selection / badge, and reload the cart, which now resolves
    ///   under the guest identity via `IdentityProvider`. Zeroing first guarantees a
    ///   *failed* reload cannot leave the previous identity's cart on screen — the list
    ///   is only reassigned when the stream yields, and a failing stream never yields.
    ///
    /// One `fetchCartItems()` refreshes everything: it streams through `CartService`, whose
    /// stream side effect updates `cartService.items` (and therefore the cart badge), so a
    /// separate `loadCartItems()` here would just re-fetch the same endpoint.
    /// The visible cart list is refreshed because dismissing the auth sheet does not retrigger
    /// the list's `.task`, so it would otherwise keep showing the previous identity's items.
    ///
    /// The catalog needs no work here: its screens re-fetch on appearance (`.task`) and on an
    /// auth-state change (`.onChange` in `ItemListView` / `ItemDetailsView`), so per-user
    /// `isFavorited` / `isAddedToCart` flags never leak between accounts. Per-user *cached*
    /// flags are cleared by `AuthManager.onDidSignOut` on every sign-out transition.
    func handleAuthChange(from oldState: AuthState, to newState: AuthState) async {
        switch newState {
        case .signedIn(let user):
            // Only merge on an interactive login; a restored launch session must not re-merge
            // a guest cart the user already merged (or skipped) earlier.
            if oldState == .guest {
                // The guest UUID persists in UserDefaults independently of auth state,
                // so it is still recoverable after the identity flipped. `AuthManager.signUp`
                // deliberately does NOT clear it before this runs, so the real guest cart
                // (not a freshly generated empty id) is what gets merged and drained.
                do {
                    try await cartService.mergeGuestCart(guestID: guestIdManager.currentGuestId, accountID: user.uid)
                } catch {
                    showToast(
                        message: "You're signed in, but your guest cart couldn't be moved into your account.",
                        style: .error
                    )
                }
            }
            
            await cartViewModel.cartListViewModel.fetchCartItems()
            
        case .guest:
            // NavigationStacks persist across tab switches because the routers live here, so a
            // deep-linked favorites item details or cart checkout screen would reappear on top of
            // the gated roots after sign-out. Pop both gated tabs back to their root: Favorites
            // then shows the sign-in prompt, Cart shows the cart list with the Buy button.
            favoritesRouter.path = NavigationPath()
            cartRouter.path = NavigationPath()
            favoritesViewModel.favoriteListViewModel.allItems = []
            cartViewModel.cartListViewModel.allItems = []
            cartViewModel.cartListViewModel.selectedIds = []
            cartService.clearItems()
            await cartViewModel.cartListViewModel.fetchCartItems()
            
        case .restoring:
            break
        }
    }
    
    func scheduleNotification() {
        guard isAuthenticated(), cartService.itemCount > 0 else {
            return
        }
        
        notificationId = AppConfigurationManager.shared.notificationManager.showNotification(
            title: "Did you forget something?",
            message: "Your items are still waiting in your cart. Come back and finish checking out!",
            timeInterval: 60
        )
    }
    
    func cancelNotification() {
        guard let id = notificationId else {
            return
        }
        
        AppConfigurationManager.shared.notificationManager.cancelSheduledNotification(withIdentifier: id)
        
        notificationId = nil
    }
    
    private func badgeText(for tab: Tab) -> String? {
        guard tab == .cart else {
            return nil
        }
        
        return cartService.itemCount > 99 ? "99+" : "\(cartService.itemCount)"
    }
}
