import Testing
@testable import Minimalist

struct AuthStateEquatableTests {

    @Test("guest is equal to itself")
    func guest_equalsItself() {
        let s1: AuthState = .guest
        let s2: AuthState = .guest
        #expect(s1 == s2)
    }

    @Test("restoring is equal to itself")
    func restoring_equalsItself() {
        let s1: AuthState = .restoring
        let s2: AuthState = .restoring
        #expect(s1 == s2)
    }

    @Test("signedIn with same user are equal")
    func signedIn_sameUser_areEqual() {
        let u = UserProfile(uid: "123", email: "test@example.com")
        let s1: AuthState = .signedIn(user: u)
        let s2: AuthState = .signedIn(user: u)
        #expect(s1 == s2)
    }

    @Test("signedIn with different users are not equal")
    func signedIn_differentUsers_areNotEqual() {
        let s1: AuthState = .signedIn(user: UserProfile(uid: "123", email: "test@example.com"))
        let s2: AuthState = .signedIn(user: UserProfile(uid: "456", email: "other@example.com"))
        #expect(s1 != s2)
    }

    @Test("guest is not equal to signedIn")
    func guest_notEqualSignedIn() {
        let s1: AuthState = .guest
        let s2: AuthState = .signedIn(user: UserProfile(uid: "123", email: "test@example.com"))
        #expect(s1 != s2)
    }

    @Test("restoring is not equal to guest")
    func restoring_notEqualGuest() {
        let s1: AuthState = .restoring
        let s2: AuthState = .guest
        #expect(s1 != s2)
    }
}