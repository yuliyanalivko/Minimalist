import Testing
import Foundation
@testable import Minimalist

struct SignInViewModelTests {

    @MainActor
    @Test("valid email passes validation")
    func validateFields_validEmail_passes() async {
        let vm = SignInViewModel(authManager: MockAuthManager())
        vm.email = "test@example.com"
        vm.password = "pass123"

        #expect(vm.validateFields())
    }

    @MainActor
    @Test("valid email with dots and plus passes")
    func validateFields_emailWithDotsAndPlus_passes() async {
        let vm = SignInViewModel(authManager: MockAuthManager())
        vm.email = "user.name+tag@example.co.uk"
        vm.password = "pass123"

        #expect(vm.validateFields())
    }

    @MainActor
    @Test("invalid email without domain fails validation")
    func validateFields_emailNoDomain_fails() async {
        let vm = SignInViewModel(authManager: MockAuthManager())
        vm.email = "test@"
        vm.password = "pass123"

        #expect(!vm.validateFields())
    }

    @MainActor
    @Test("invalid email without at sign fails validation")
    func validateFields_emailNoAtSign_fails() async {
        let vm = SignInViewModel(authManager: MockAuthManager())
        vm.email = "testexample.com"
        vm.password = "pass123"

        #expect(!vm.validateFields())
    }

    @MainActor
    @Test("empty email fails validation")
    func validateFields_emptyEmail_fails() async {
        let vm = SignInViewModel(authManager: MockAuthManager())
        vm.email = ""
        vm.password = "pass123"

        #expect(!vm.validateFields())
    }

    @MainActor
    @Test("whitespace-only email fails validation")
    func validateFields_whitespaceEmail_fails() async {
        let vm = SignInViewModel(authManager: MockAuthManager())
        vm.email = "   "
        vm.password = "pass123"

        #expect(!vm.validateFields())
    }

    @MainActor
    @Test("isValidEmail accepts standard emails")
    func isValidEmail_standardEmails_accepted() async {
        let vm = SignInViewModel(authManager: MockAuthManager())

        #expect(vm.isValidEmail("user@example.com"))
        #expect(vm.isValidEmail("test.email@domain.org"))
    }

    @MainActor
    @Test("isValidEmail rejects emails without domain")
    func isValidEmail_noDomain_rejected() async {
        let vm = SignInViewModel(authManager: MockAuthManager())

        #expect(!vm.isValidEmail("user@"))
        #expect(!vm.isValidEmail("@domain.com"))
    }

    @MainActor
    @Test("isValidEmail rejects empty string")
    func isValidEmail_empty_rejected() async {
        let vm = SignInViewModel(authManager: MockAuthManager())

        #expect(!vm.isValidEmail(""))
    }

    @MainActor
    @Test("handleSubmit success sets successDismissed and clears error")
    func handleSubmit_success_setsSuccessDismissed() async {
        let mockAuth = MockAuthManager()
        let vm = SignInViewModel(authManager: mockAuth)
        vm.email = "test@example.com"
        vm.password = "password123"

        await vm.handleSubmit()

        #expect(vm.successDismissed == true)
        #expect(vm.errorMessage == nil)
        #expect(mockAuth.signInCalled == true)
    }

    @MainActor
    @Test("handleSubmit success clears loading after completion")
    func handleSubmit_success_clearsLoading() async {
        let mockAuth = MockAuthManager()
        let vm = SignInViewModel(authManager: mockAuth)
        vm.email = "test@example.com"
        vm.password = "password123"

        await vm.handleSubmit()

        #expect(vm.isLoading == false)
    }

    @MainActor
    @Test("handleSubmit with invalid email does not call auth")
    func handleSubmit_invalidEmail_doesNotCallAuth() async {
        let mockAuth = MockAuthManager()
        let vm = SignInViewModel(authManager: mockAuth)
        vm.email = "invalid"
        vm.password = "password123"

        await vm.handleSubmit()

        #expect(mockAuth.signInCalled == false)
        #expect(vm.isLoading == false)
    }

    @MainActor
    @Test("handleSubmit with empty password does not call auth")
    func handleSubmit_emptyPassword_doesNotCallAuth() async {
        let mockAuth = MockAuthManager()
        let vm = SignInViewModel(authManager: mockAuth)
        vm.email = "test@example.com"
        vm.password = ""

        await vm.handleSubmit()

        #expect(mockAuth.signInCalled == false)
    }

    @MainActor
    @Test("handleSubmit with auth failure sets errorMessage")
    func handleSubmit_authFailure_setsError() async {
        let mockAuth = MockAuthManager()
        mockAuth.shouldSignInError = NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid credentials"])
        let vm = SignInViewModel(authManager: mockAuth)
        vm.email = "test@example.com"
        vm.password = "password123"

        await vm.handleSubmit()

        #expect(vm.errorMessage == "Invalid credentials")
        #expect(vm.successDismissed == false)
        #expect(vm.isLoading == false)
    }
}
