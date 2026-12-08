import Foundation

protocol AuthManaging {
    var authState: AuthState { get }
    /// True when a Firebase user is currently signed in.
    var isAuthenticated: Bool { get }
    func restoreSession() async
    func signIn(email: String, password: String) async throws
    func signUp(email: String, password: String, name: String) async throws
    func signOut() async throws
    /// Updates the analytics tracker used for all subsequent auth operations.
    func updateAnalyticsProvider(_ provider: (any AnalyticsTracking)?)
}
