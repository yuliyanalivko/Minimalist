import XCTest
@testable import Minimalist

final class AuthManagerTests: XCTestCase {
    func testInitialStateIsRestoring() async {
        let manager = AuthManager()
        guard case .restoring = manager.authState else {
            XCTFail("Initial auth state should be .restoring before restoreSession()")
            return
        }
    }

    func testIsAuthenticatedFalseWhenSignedOut() async {
        let manager = AuthManager()
        await manager.restoreSession()
        XCTAssertFalse(manager.isAuthenticated)
    }

    func testRestoreSessionWhenNoUser() async {
        // In the test bundle Firebase is not configured, so restoreSession()
        // must degrade gracefully to .signedOut instead of crashing.
        let manager = AuthManager()
        await manager.restoreSession()
        guard case .signedOut = manager.authState else {
            XCTFail("Auth state should be .signedOut when no Firebase user")
            return
        }
    }
}
