import Foundation

enum AuthState {
    /// Session is being restored from the Firebase Keychain (app launch).
    case restoring
    case signedOut
    case signedIn(user: User)
}
