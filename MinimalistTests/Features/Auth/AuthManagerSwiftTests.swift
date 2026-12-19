import Testing
@testable import Minimalist

struct AuthManagerSwiftTests {

    @Test("authState initial value is restoring")
    func init_authStateRestoring() {
        let manager = AuthManager()
        #expect(manager.authState == .restoring)
    }

    @Test("isAuthenticated is false when authState is restoring")
    func isAuthenticated_restoring_returnsFalse() {
        let manager = AuthManager()
        #expect(!manager.isAuthenticated)
    }

    @Test("signOut degrades gracefully when Firebase is not configured")
    func signOut_noFirebase_degradesGracefully() async {
        let manager = AuthManager()
        try? await manager.signOut()
        #expect(manager.authState == .guest)
    }

    @Test("isAuthenticated is true when authState is signedIn")
    func isAuthenticated_signedIn_returnsTrue() async {
        let mockAuth = MockAuthManager()
        mockAuth.authState = .signedIn(user: UserProfile(uid: "123", email: "test@example.com"))
        #expect(mockAuth.isAuthenticated)
    }
}
