import Foundation

enum AuthState: Equatable {
    /// Session is being restored from the Firebase Keychain (app launch).
    case restoring
    case signedOut
    case signedIn(user: User)
}
