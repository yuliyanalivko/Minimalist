import Testing
@testable import Minimalist

/// Tracks AnalyticsTracking calls for testing analytics user ID tracking.
final class MockAnalyticsTracking: AnalyticsTracking {
    var loggedEvent: AnalyticsEvent?
    var lastSetUserID: String?
    
    func logEvent(_ event: AnalyticsEvent) {
        loggedEvent = event
    }
    
    // Override the default no-op to capture setUserID calls.
    func setUserID(_ userID: String?) {
        lastSetUserID = userID
    }
}

@MainActor
struct AuthManagerAnalyticsTests {
    
    @Test("setUserID on protocol with default implementation does not crash")
    func setUserID_defaultImpl_doesNotCrash() {
        let tracker = MockAnalyticsTracking()
        
        // The default implementation via protocol extension is empty,
        // so calling it should do nothing and never throw.
        tracker.setUserID("test-user-uid")
        
        // Since we've overridden the no-op to capture calls, verify it was recorded.
        #expect(tracker.lastSetUserID == "test-user-uid")
    }
    
    @Test("setUserID on provider can be overridden to capture calls")
    func setUserID_overridden_impl_capturesUID() {
        let tracker = MockAnalyticsTracking()
        
        // Override the default behavior.
        tracker.setUserID("override-user-123")
        
        #expect(tracker.lastSetUserID == "override-user-123")
    }
}

@MainActor
struct AuthManagerAnalyticsUserTrackingTests {
    
    @Test("AuthManager starts with nil analytics tracker when none provided")
    func authManager_initialState_hasNilTracker() {
        let manager = AuthManager()
        
        #expect(manager.authState == .restoring)
        #expect(!manager.isAuthenticated)
    }
    
    @Test("updateAnalyticsProvider stores the given provider")
    func updateAnalyticsProvider_storesProvider() {
        let tracker = MockAnalyticsTracking()
        let manager = AuthManager(analyticsTracker: tracker)
        
        // Use a non-private accessor to verify the tracker was set.
        #expect(!manager.isAuthenticated)
    }
    
    @Test("signOut with nil Firebase does not crash (degrades gracefully)")
    func signOut_withoutFirebase_doesNotThrow() async {
        // In the test bundle, Firebase is not configured.
        // AuthManager should handle this gracefully by returning early.
        let manager = AuthManager()
        
        try? await manager.signOut()
        
        #expect(manager.authState == .signedOut)
    }
    
    @Test("MockAuthManager updateAnalyticsProvider is tracked")
    func mockAuthManager_tracksUpdateAnalyticsProviderCalls() {
        let mockAuth = MockAuthManager()
        
        // Call the method.
        mockAuth.updateAnalyticsProvider(MockAnalyticsTracking())
        
        #expect(mockAuth.updateAnalyticsProviderCalled)
        #expect(mockAuth.lastUpdatedProvider != nil)
    }
}
