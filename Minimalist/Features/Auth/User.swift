import Foundation
import FirebaseAuth

struct User {
    let uid: String
    let email: String?
    // Add other needed fields as needed
    init(uid: String = "", email: String? = nil) {
        self.uid = uid
        self.email = email
    }
}
