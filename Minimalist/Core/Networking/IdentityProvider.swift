import Foundation

/// Provides the current user identity for API requests.
/// Returns a Firebase UID when signed in, otherwise falls back to a persisted guest UUID.
protocol IdentityProviding {
    /// The current user ID to use as the `User-ID` header.
    var currentUserID: String { get }
}

/// Concrete identity provider backed by `AuthManaging` and a guest ID manager.
final class IdentityProvider: IdentityProviding {
    
    static let shared = IdentityProvider()
    
    private let authManager: AuthManaging
    private let guestIdManager: GuestIdManaging
    
    /// Creates an identity provider with the given dependencies.
    /// In production, `authManager` and `guestIdManager` use their real implementations.
    init(
        authManager: AuthManaging = AuthManager(),
        guestIdManager: GuestIdManaging = GuestIdManager()
    ) {
        self.authManager = authManager
        self.guestIdManager = guestIdManager
    }
    
    var currentUserID: String {
        if case .signedIn(let user) = authManager.authState {
            return user.uid
        }
        // Guest fallback — never returns an empty string in production.
        return guestIdManager.currentGuestId
    }
}
