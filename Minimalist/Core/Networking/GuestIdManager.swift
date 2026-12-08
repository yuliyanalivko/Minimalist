import Foundation

/// Manages a persistent guest user ID stored in UserDefaults.
protocol GuestIdManaging {
    /// Returns the persisted guest ID, generating and persisting one if none exists.
    var currentGuestId: String { get }
}

final class GuestIdManager: GuestIdManaging {
    
    private let defaults: UserDefaults
    private let key: String
    
    init(defaults: UserDefaults = .standard, key: String = UserDefaultsKey.guestUserId.rawValue) {
        self.defaults = defaults
        self.key = key
    }
    
    var currentGuestId: String {
        if let existing = defaults.string(forKey: key), !existing.isEmpty {
            return existing
        }
        
        let newGuestId = UUID().uuidString
        defaults.set(newGuestId, forKey: key)
        return newGuestId
    }
    
    /// Removes the persisted guest ID from UserDefaults.
    func clearGuestId() {
        defaults.removeObject(forKey: key)
    }
}
