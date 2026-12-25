import Testing
@testable import Minimalist

/// Covers `IdentityProvider`, the single source of the `User-ID` header. The plan's Risk 1
/// requires that the active identity is the account UID when signed in and a persisted
/// per-device guest UUID otherwise (including offline / mid-restore).
struct IdentityProviderTests {
    
    @Test("Should return the account uid when signed in")
    func currentUserID_signedIn_returnsAccountUid() {
        let auth = MockAuthManager()
        auth.authState = .signedIn(user: UserProfile(uid: "account-uid", email: "user@example.com"))
        let guest = MockGuestIdManager(guestId: "guest-uuid")
        let provider = IdentityProvider(authManager: auth, guestIdManager: guest)
        
        #expect(provider.currentUserID == "account-uid")
    }
    
    @Test("Should fall back to the persisted guest id when guest")
    func currentUserID_guest_returnsGuestId() {
        let auth = MockAuthManager()
        auth.authState = .guest
        let guest = MockGuestIdManager(guestId: "guest-uuid")
        let provider = IdentityProvider(authManager: auth, guestIdManager: guest)
        
        #expect(provider.currentUserID == "guest-uuid")
    }
    
    @Test("Should fall back to the persisted guest id while the session is still restoring")
    func currentUserID_restoring_returnsGuestId() {
        let auth = MockAuthManager()
        auth.authState = .restoring
        let guest = MockGuestIdManager(guestId: "guest-uuid")
        let provider = IdentityProvider(authManager: auth, guestIdManager: guest)
        
        #expect(provider.currentUserID == "guest-uuid")
    }
    
    @Test("Should follow the auth manager's identity as it changes")
    func currentUserID_tracksAuthManagerTransitions() {
        let auth = MockAuthManager()
        let guest = MockGuestIdManager(guestId: "guest-uuid")
        let provider = IdentityProvider(authManager: auth, guestIdManager: guest)
        
        auth.authState = .guest
        #expect(provider.currentUserID == "guest-uuid")
        
        auth.authState = .signedIn(user: UserProfile(uid: "account-uid", email: "user@example.com"))
        #expect(provider.currentUserID == "account-uid")
        
        auth.authState = .guest
        #expect(provider.currentUserID == "guest-uuid")
    }
}