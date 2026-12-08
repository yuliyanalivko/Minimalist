import Testing
@testable import Minimalist

struct UserEquatableTests {

    @Test("two Users with same uid and email are equal")
    func usersWithSameUidAndEmail_areEqual() {
        let user1 = User(uid: "123", email: "test@example.com")
        let user2 = User(uid: "123", email: "test@example.com")
        #expect(user1 == user2)
    }

    @Test("two Users with different uid are not equal")
    func usersWithDifferentUid_areNotEqual() {
        let user1 = User(uid: "123", email: "test@example.com")
        let user2 = User(uid: "456", email: "test@example.com")
        #expect(user1 != user2)
    }

    @Test("two Users with same uid but different email are not equal")
    func usersWithSameUidDifferentEmail_areNotEqual() {
        let user1 = User(uid: "123", email: "test@example.com")
        let user2 = User(uid: "123", email: "other@example.com")
        #expect(user1 != user2)
    }

    @Test("two Users with nil email and same uid are equal")
    func usersWithNilEmailAndSameUid_areEqual() {
        let user1 = User(uid: "123", email: nil)
        let user2 = User(uid: "123", email: nil)
        #expect(user1 == user2)
    }

    @Test("Users with same uid but one nil and one non-nil email are not equal")
    func usersWithSameUidOneNilEmail_areNotEqual() {
        let user1 = User(uid: "123", email: nil)
        let user2 = User(uid: "123", email: "test@example.com")
        #expect(user1 != user2)
    }
}
