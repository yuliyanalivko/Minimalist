import Testing
import Foundation
@testable import Minimalist

struct AuthErrorLocalizedErrorTests {

    @Test("noCurrentUser returns Firebase not configured description")
    func noCurrentUser_errorDescription() {
        let error = AuthError.noCurrentUser
        #expect(error.localizedDescription == "Firebase is not configured.")
    }

    @Test("signInFailed with specific message returns that message")
    func signInFailed_withSpecificMessage_returnsMessage() {
        let error = AuthError.signInFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid email or password"]))
        #expect(error.localizedDescription == "Invalid email or password")
    }

    @Test("signInFailed with empty localizedDescription returns fallback")
    func signInFailed_emptyDescription_returnsFallback() {
        // Use NSLocalizedDescriptionKey set to empty string for truly empty description
        let error = AuthError.signInFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: ""]))
        #expect(error.localizedDescription == "There was a problem signing in. Please check your email and password, then try again.")
    }

    @Test("signInFailed with Firebase credential error returns fallback")
    func signInFailed_firebaseCredential_returnsFallback() {
        let error = AuthError.signInFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "The supplied auth credential is malformed"]))
        #expect(error.localizedDescription == "There was a problem signing in. Please check your email and password, then try again.")
    }

    @Test("signUpFailed with specific message returns that message")
    func signUpFailed_withSpecificMessage_returnsMessage() {
        let error = AuthError.signUpFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Email already in use"]))
        #expect(error.localizedDescription == "Email already in use")
    }

    @Test("signUpFailed with empty localizedDescription returns fallback")
    func signUpFailed_emptyDescription_returnsFallback() {
        let error = AuthError.signUpFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: ""]))
        #expect(error.localizedDescription == "There was a problem creating your account. Please check your details and try again.")
    }

    @Test("signOutFailed with specific message returns that message")
    func signOutFailed_withSpecificMessage_returnsMessage() {
        let error = AuthError.signOutFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Session expired"]))
        #expect(error.localizedDescription == "Session expired")
    }

    @Test("signOutFailed with empty localizedDescription returns fallback")
    func signOutFailed_emptyDescription_returnsFallback() {
        let error = AuthError.signOutFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: ""]))
        #expect(error.localizedDescription == "Could not sign out.")
    }

    @Test("signOutFailed with non-empty message returns the message")
    func signOutFailed_withMessage_returnsMessage() {
        let error = AuthError.signOutFailed(NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Not signed in"]))
        #expect(error.localizedDescription == "Not signed in")
    }
}
