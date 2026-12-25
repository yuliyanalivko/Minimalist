import Foundation

@testable import Minimalist

/// A testable identity provider that returns a known user ID.
final class MockIdentityProvider: IdentityProviding {
    let currentUserID: String
    
    init(userID: String) {
        self.currentUserID = userID
    }
}
