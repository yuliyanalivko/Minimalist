import Foundation
@testable import Minimalist

/// A testable guest ID manager returning a fixed guest identifier.
final class MockGuestIdManager: GuestIdManaging {
    let currentGuestId: String
    
    init(guestId: String = "guest-uuid-test") {
        self.currentGuestId = guestId
    }
}
