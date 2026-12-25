import Foundation

enum AuthState: Equatable {
    /// Session is being restored from the Firebase Keychain (app launch).
    case restoring
    /// No authenticated user: the app runs under the per-device guest identity.
    case guest
    case signedIn(user: UserProfile)
}