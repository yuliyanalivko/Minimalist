import Foundation
@testable import Minimalist

final class MockAuthManager: AuthManaging {
    var authState: AuthState = .guest
    var isAuthenticated: Bool {
        if case .signedIn = authState { return true }
        return false
    }

    var restoreSessionCalled = false
    var signInCalled = false
    var signUpCalled = false
    var signOutCalled = false
    var updateAnalyticsProviderCalled = false
    var lastUpdatedProvider: (any AnalyticsTracking)?

    var shouldRestoreError: Error?
    var shouldSignInError: Error?
    var shouldSignUpError: Error?
    var shouldSignOutError: Error?

    func restoreSession() async {
        restoreSessionCalled = true
        if let error = shouldRestoreError {
            authState = .guest
        }
    }

    func signIn(email: String, password: String) async throws {
        signInCalled = true
        if let error = shouldSignInError {
            throw error
        }
        authState = .signedIn(user: UserProfile(uid: "mock-uid", email: email))
    }

    func signUp(email: String, password: String, name: String) async throws {
        signUpCalled = true
        if let error = shouldSignUpError {
            throw error
        }
        authState = .signedIn(user: UserProfile(uid: "mock-uid", email: email, name: name))
    }

    func signOut() async throws {
        signOutCalled = true
        if let error = shouldSignOutError {
            throw error
        }
        authState = .guest
    }
    
    func updateAnalyticsProvider(_ provider: (any AnalyticsTracking)?) {
        updateAnalyticsProviderCalled = true
        lastUpdatedProvider = provider
    }
}
