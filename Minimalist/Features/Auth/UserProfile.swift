import Foundation
import FirebaseAuth

/// Lightweight snapshot of the authenticated user surfaced to the app.
///
/// `name` mirrors the Firebase `displayName`; it is persisted on sign-up (via a
/// profile change request) so it survives session restore and re-login.
struct UserProfile: Equatable {
    let uid: String
    let email: String?
    let name: String?
    // Add other needed fields as needed
    init(uid: String = "", email: String? = nil, name: String? = nil) {
        self.uid = uid
        self.email = email
        self.name = name
    }
}