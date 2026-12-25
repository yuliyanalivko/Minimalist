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
    @ObservationIgnored
    private nonisolated(unsafe) var idTokenListenerHandle: NSObjectProtocol?
    @ObservationIgnored
    private nonisolated(unsafe) var unauthorizedObserver: NSObjectProtocol?
    private var isConfigured = false
    
    private var analyticsTracker: (any AnalyticsTracking)?
    
    /// Invoked whenever the manager transitions to `.guest` *from a signed-in state*
    /// (interactive sign-out, remote sign-out, or a 401). The composition root uses it
    /// to clear per-user cached data. It deliberately does **not** fire for a launch
    /// that simply resolves to guest — that must not wipe the persisted guest cart.
    @ObservationIgnored
    var onDidSignOut: (() -> Void)?
    
    /// Invoked with a user-facing message when a sign-out was forced externally
    /// (e.g. the session was invalidated on another device). Interactive sign-out and
    /// 401 paths present their own messaging, so this is not called for those.
    @ObservationIgnored
    var onForcedSignOut: ((String) -> Void)?
    
    init(analyticsTracker: (any AnalyticsTracking)? = nil) {
        self.analyticsTracker = analyticsTracker
    }
    
    deinit {
        if let handle = authListenerHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
        if let handle = idTokenListenerHandle {
            Auth.auth().removeIDTokenDidChangeListener(handle)
        }
        if let observer = unauthorizedObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }
    
    // MARK: - AuthManaging
    
    var isAuthenticated: Bool {
        if case .signedIn = authState { return true }
        return false
    }
    
    private var isGuest: Bool {
        if case .guest = authState { return true }
        return false
    }
    
    private var isSignedIn: Bool {
        if case .signedIn = authState { return true }
        return false
    }
    
    func restoreSession() async {
        if !isConfigured {
            registerListeners()
            registerUnauthorizedObserver()
            isConfigured = true
        }
        
        guard let firebaseUser = currentFirebaseUser() else {
            enterGuestState()
            return
        }
        let user = makeUserProfile(from: firebaseUser)
        setAnalyticsUserID(user.uid)
        authState = .signedIn(user: user)
    }
    
    func signIn(email: String, password: String) async throws {
        guard let auth = firebaseAuth() else {
            throw AuthError.signInFailed(NSError(domain: "Firebase not configured", code: -1))
        }
        do {
            let result = try await auth.signIn(withEmail: email, password: password)
            let user = makeUserProfile(from: result.user)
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
            
            // Persist the collected name as the Firebase displayName so it survives
            // session restore and subsequent logins. Best effort: a failure here must
            // not fail an otherwise successful sign-up.
            if !name.isEmpty {
                let changeRequest = result.user.createProfileChangeRequest()
                changeRequest.displayName = name
                try? await changeRequest.commitChanges()
            }
            
            // IMPORTANT: do NOT clear the guest id here. The guest→account cart merge
            // (MainTabViewModel.handleAuthChange) reads the persisted guest id *after*
            // this transition. Clearing it first would make the merge run against a
            // freshly generated empty guest id and orphan the real guest cart.
            let user = UserProfile(uid: result.user.uid, email: result.user.email, name: name)
            setAnalyticsUserID(user.uid)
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
            enterGuestState()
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
    
    /// Builds the app-facing profile from a Firebase user, preserving `displayName`.
    private func makeUserProfile(from firebaseUser: FirebaseAuth.User) -> UserProfile {
        UserProfile(uid: firebaseUser.uid, email: firebaseUser.email, name: firebaseUser.displayName)
    }
    
    /// Idempotently transitions to `.guest`, clears analytics, and — only when leaving a
    /// signed-in state — notifies the composition root to clear per-user cached data.
    /// Safe to call from every sign-out path (interactive, remote, 401).
    private func enterGuestState() {
        let wasSignedIn = isSignedIn
        guard !isGuest else { return }
        setAnalyticsUserID(nil)
        authState = .guest
        if wasSignedIn {
            onDidSignOut?()
        }
    }
    
    /// Handles an HTTP 401 from the backend: the active identity was rejected, so force a
    /// sign-out. The transition runs first (so the state listener that `signOut()` triggers
    /// sees `.guest` and stays a no-op), and no extra toast is shown — the 401 error itself
    /// carries a "session expired" message that the originating view surfaces.
    @MainActor
    private func handleUnauthorizedResponse() {
        guard isSignedIn else { return }
        enterGuestState()
        try? firebaseAuth()?.signOut()
    }
    
    private func registerListeners() {
        guard let auth = firebaseAuth() else { return }
        
        authListenerHandle = auth.addStateDidChangeListener { [weak self] _, firebaseUser in
            Task { @MainActor in
                guard let self else { return }
                if let firebaseUser {
                    // Idempotent: signIn/signUp already set the state for this user. Without
                    // this guard the listener would emit a second `.signedIn` transition
                    // (differing only by `name`) and re-run the auth-change side effects.
                    if case .signedIn(let existing) = self.authState, existing.uid == firebaseUser.uid {
                        return
                    }
                    let user = self.makeUserProfile(from: firebaseUser)
                    self.setAnalyticsUserID(user.uid)
                    self.authState = .signedIn(user: user)
                } else {
                    // Remote sign-out / session invalidation. Idempotent: interactive
                    // sign-out already transitioned to `.guest` (no duplicate toast).
                    guard !self.isGuest else { return }
                    self.enterGuestState()
                    self.onForcedSignOut?("You've been signed out")
                }
            }
        }
        
        // The plan also calls for tracking token refresh. The ID-token listener fires
        // whenever Firebase refreshes the identity token, and with a `nil` user when the
        // session is invalidated. Mirror that into the state as a safety net (the state
        // listener is the primary sign-out signal, so no toast here).
        idTokenListenerHandle = auth.addIDTokenDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                guard let self, user == nil else { return }
                guard !self.isGuest else { return }
                self.enterGuestState()
            }
        }
    }
    
    private func registerUnauthorizedObserver() {
        unauthorizedObserver = NotificationCenter.default.addObserver(
            forName: .minimalistDidReceiveUnauthorized,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleUnauthorizedResponse()
            }
        }
    }
}
