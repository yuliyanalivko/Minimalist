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

@Observable final class AuthManager: AuthManaging {
    private(set) var authState: AuthState = .restoring
    // Non-isolated handle: safe to read/clear from deinit.
    private var authListenerHandle: AuthStateDidChangeListenerHandle?
    private var isConfigured = false

    init() {}

    deinit {
        // Only touch Auth.auth() if a listener was actually registered
        // (i.e. Firebase was configured). Avoids a fatal error in tests
        // where Firebase is never set up.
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
        // Register listeners only after Firebase is configured (called from
        // AppConfigurationManager.performInitialization() after configureFirebase()).
        if !isConfigured {
            registerListeners()
            isConfigured = true
        }

        guard let firebaseUser = currentFirebaseUser() else {
            authState = .signedOut
            return
        }
        let user = User(uid: firebaseUser.uid, email: firebaseUser.email)
        authState = .signedIn(user: user)
    }

    func signIn(email: String, password: String) async throws {
        guard let auth = firebaseAuth() else {
            throw AuthError.signInFailed(AuthError.noCurrentUser)
        }
        do {
            let result = try await auth.signIn(withEmail: email, password: password)
            let user = User(uid: result.user.uid, email: result.user.email)
            authState = .signedIn(user: user)
        } catch {
            throw AuthError.signInFailed(error)
        }
    }

    func signUp(email: String, password: String) async throws {
        guard let auth = firebaseAuth() else {
            throw AuthError.signUpFailed(AuthError.noCurrentUser)
        }
        do {
            let result = try await auth.createUser(withEmail: email, password: password)
            let user = User(uid: result.user.uid, email: result.user.email)
            authState = .signedIn(user: user)
        } catch {
            throw AuthError.signUpFailed(error)
        }
    }

    func signOut() async throws {
        guard let auth = firebaseAuth() else {
            authState = .signedOut
            return
        }
        do {
            try auth.signOut()
            authState = .signedOut
        } catch {
            throw AuthError.signOutFailed(error)
        }
    }

    // MARK: - Private

    /// Returns the shared `Auth` instance only when a Firebase app is
    /// configured. In the test bundle (no `GoogleService-Info.plist`) this
    /// returns `nil` so callers can degrade gracefully instead of crashing.
    private func firebaseAuth() -> Auth? {
        FirebaseApp.app() == nil ? nil : Auth.auth()
    }

    private func currentFirebaseUser() -> FirebaseAuth.User? {
        firebaseAuth()?.currentUser
    }

    private func registerListeners() {
        guard let auth = firebaseAuth() else { return }

        // Auth state changes (login / logout / session expiry). Token refresh
        // is handled internally by Firebase and surfaces through this same
        // state listener, so a separate didRefreshToken hook is not required.
        authListenerHandle = auth.addStateDidChangeListener { [weak self] _, firebaseUser in
            Task { @MainActor in
                guard let self else { return }
                if let firebaseUser {
                    let user = User(uid: firebaseUser.uid, email: firebaseUser.email)
                    self.authState = .signedIn(user: user)
                } else {
                    self.authState = .signedOut
                }
            }
        }
    }
}
