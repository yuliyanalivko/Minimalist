import Testing
import Foundation
@testable import Minimalist

/// Covers the persisted guest UUID (plan Risk 1): it must be generated once, survive across
/// instances, be cleared deliberately, and — crucially — be unique per device/store so two
/// devices never share a backend cart.
struct GuestIdManagerTests {
    
    /// An isolated UserDefaults suite unique per call, so tests never read another test's
    /// (or the host app's) persisted guest id.
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "GuestIdManagerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }
    
    @Test("Should generate a non-empty guest id on first access")
    func currentGuestId_firstAccess_generatesNonEmptyId() {
        let manager = GuestIdManager(defaults: makeIsolatedDefaults())
        
        #expect(manager.currentGuestId.isEmpty == false)
    }
    
    @Test("Should persist the generated id across manager instances sharing the same store")
    func currentGuestId_persistsAcrossInstances() {
        let defaults = makeIsolatedDefaults()
        let first = GuestIdManager(defaults: defaults).currentGuestId
        let second = GuestIdManager(defaults: defaults).currentGuestId
        
        #expect(first == second)
    }
    
    @Test("Should return an already-persisted id without generating a new one")
    func currentGuestId_existingValue_isReturnedAsIs() {
        let defaults = makeIsolatedDefaults()
        defaults.set("existing-guest-id", forKey: UserDefaultsKey.guestUserId.rawValue)
        let manager = GuestIdManager(defaults: defaults)
        
        #expect(manager.currentGuestId == "existing-guest-id")
    }
    
    @Test("Should generate a different id after the persisted one is cleared")
    func currentGuestId_afterClear_generatesDifferentId() {
        let defaults = makeIsolatedDefaults()
        let manager = GuestIdManager(defaults: defaults)
        let original = manager.currentGuestId
        manager.clearGuestId()
        let regenerated = manager.currentGuestId
        
        #expect(original != regenerated)
    }
    
    @Test("Should give separate devices (isolated stores) different guest ids")
    func currentGuestId_separateStores_differ() {
        let deviceA = GuestIdManager(defaults: makeIsolatedDefaults()).currentGuestId
        let deviceB = GuestIdManager(defaults: makeIsolatedDefaults()).currentGuestId
        
        #expect(deviceA != deviceB)
    }
}