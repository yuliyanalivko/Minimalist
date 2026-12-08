import Foundation
import Firebase
import FirebaseAuth
import SwiftUI

enum AuthError: Error {
    case noCurrentUser
    case signInFailed(Error)
    case signUpFailed(Error)
    case signOutFailed(Error)
}

extension AuthError: LocalizedError {
    var errorDescription: String? {
        let fallbackSignIn = "There was a problem signing in. Please check your email and password, then try again."
        let fallbackSignUp = "There was a problem creating your account. Please check your details and try again."
        let fallbackSignOut = "Could not sign out."

        switch self {
        case .noCurrentUser:
            return "Firebase is not configured."
        case .signInFailed(let error):
            // Filter Firebase's generic/malformed credential messages to fallback
            let desc = error.localizedDescription
            if !desc.isEmpty && !desc.contains("The supplied auth credential") {
                return desc
            }
            return fallbackSignIn
        case .signUpFailed(let error):
            let desc = error.localizedDescription
            if !desc.isEmpty && !desc.contains("The supplied auth credential") {
                return desc
            }
            return fallbackSignUp
        case .signOutFailed(let error):
            let desc = error.localizedDescription
            return !desc.isEmpty ? desc : fallbackSignOut
        }
    }
}


@Observable final class AuthManager: AuthManaging {
    
    private(set) var authState: AuthState = .restoring
    @ObservationIgnored
    private nonisolated(unsafe) var authListenerHandle: AuthStateDidChangeListenerHandle?
    private var isConfigured = false
    
    private var analyticsTracker: (any AnalyticsTracking)?

    init(analyticsTracker: (any AnalyticsTracking)? = nil) {
        self.analyticsTracker = analyticsTracker
    }
    
    deinit {
        if let handle = authListenerHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
    
    // MARK: - AuthManaging
    
    var isAuthenticated: Bool {
        if case .signedIn = authState { return true }
        return false
    }
    
    func restoreSession() async {
        if !isConfigured {
            registerListeners()
            isConfigured = true
        }
        
        guard let firebaseUser = currentFirebaseUser() else {
            authState = .signedOut
            return
        }
        let user = User(uid: firebaseUser.uid, email: firebaseUser.email)
        setAnalyticsUserID(user.uid)
        authState = .signedIn(user: user)
    }
    
    func signIn(email: String, password: String) async throws {
        guard let auth = firebaseAuth() else {
            throw AuthError.signInFailed(NSError(domain: "Firebase not configured", code: -1))
        }
        do {
            let result = try await auth.signIn(withEmail: email, password: password)
            let user = User(uid: result.user.uid, email: result.user.email)
            setAnalyticsUserID(user.uid)
            authState = .signedIn(user: user)
        } catch {
            throw AuthError.signInFailed(error)
        }
    }
    
    func signUp(email: String, password: String, name: String) async throws {
        guard let auth = firebaseAuth() else {
            throw AuthError.signUpFailed(NSError(domain: "Firebase not configured", code: -1))
        }
        do {
            let result = try await auth.createUser(withEmail: email, password: password)
            let user = User(uid: result.user.uid, email: result.user.email, name: name)
            setAnalyticsUserID(user.uid)
            clearGuestId()
            authState = .signedIn(user: user)
        } catch {
            throw AuthError.signUpFailed(error)
        }
    }
    
    func signOut() async throws {
        guard let auth = firebaseAuth() else {
            setAnalyticsUserID(nil)
            throw AuthError.signOutFailed(NSError(domain: "Firebase not configured", code: -1))
        }
        do {
            try auth.signOut()
            setAnalyticsUserID(nil)
            authState = .signedOut
        } catch {
            throw AuthError.signOutFailed(error)
        }
    }
    
    // MARK: - Public
    
    /// Updates the analytics tracker used for all subsequent auth operations.
    func updateAnalyticsProvider(_ provider: (any AnalyticsTracking)?) {
        analyticsTracker = provider
    }
    
    // MARK: - Private
    
    private func firebaseAuth() -> Auth? {
        FirebaseApp.app() == nil ? nil : Auth.auth()
    }
    
    private func currentFirebaseUser() -> FirebaseAuth.User? {
        firebaseAuth()?.currentUser
    }
    
    private func setAnalyticsUserID(_ userID: String?) {
        analyticsTracker?.setUserID(userID)
    }
    
    private func clearGuestId() {
        GuestIdManager().clearGuestId()
    }
    
    private func registerListeners() {
        guard let auth = firebaseAuth() else { return }
        
        authListenerHandle = auth.addStateDidChangeListener { [weak self] _, firebaseUser in
            Task { @MainActor in
                guard let self else { return }
                if let firebaseUser {
                    let user = User(uid: firebaseUser.uid, email: firebaseUser.email)
                    self.setAnalyticsUserID(user.uid)
                    self.authState = .signedIn(user: user)
                } else {
                    self.setAnalyticsUserID(nil)
                    self.authState = .signedOut
                }
            }
        }
    }
}
