import Foundation
import FirebaseAuth

struct User: Equatable {
    let uid: String
    let email: String?
    let name: String?
    // Add other needed fields as needed
    init(uid: String = "", email: String? = nil, name: String? = "") {
        self.uid = uid
        self.email = email
        self.name = name
    }
}
