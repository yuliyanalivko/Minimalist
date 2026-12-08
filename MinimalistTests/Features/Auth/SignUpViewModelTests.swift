import Testing
import Foundation
@testable import Minimalist

struct SignUpViewModelTests {

    @MainActor
    @Test("empty name fails validation")
    func validateFields_emptyName_fails() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = ""
        vm.email = "test@example.com"
        vm.password = "pass123"
        vm.confirmPassword = "pass123"
        #expect(!vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("valid name passes validation")
    func validateFields_validName_passes() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John Doe"
        vm.email = "test@example.com"
        vm.password = "pass123"
        vm.confirmPassword = "pass123"
        #expect(vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("invalid email fails validation")
    func validateFields_invalidEmail_fails() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "invalid"
        vm.password = "pass123"
        vm.confirmPassword = "pass123"
        #expect(!vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("valid email passes validation")
    func validateFields_validEmail_passes() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "test@example.com"
        vm.password = "pass123"
        vm.confirmPassword = "pass123"
        #expect(vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("password shorter than 6 chars fails validation")
    func validateFields_passwordTooShort_fails() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "test@example.com"
        vm.password = "12345"
        vm.confirmPassword = "12345"
        #expect(!vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("password exactly 6 chars passes validation")
    func validateFields_passwordSixChars_passes() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "test@example.com"
        vm.password = "123456"
        vm.confirmPassword = "123456"
        #expect(vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("password longer than 6 chars passes validation")
    func validateFields_passwordLonger_passes() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "test@example.com"
        vm.password = "longpassword123"
        vm.confirmPassword = "longpassword123"
        #expect(vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("mismatched passwords fail validation")
    func validateFields_mismatchedPasswords_fails() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "test@example.com"
        vm.password = "pass123"
        vm.confirmPassword = "pass456"
        #expect(!vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("matching passwords pass validation")
    func validateFields_matchingPasswords_passes() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "test@example.com"
        vm.password = "pass123"
        vm.confirmPassword = "pass123"
        #expect(vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("all fields valid passes validation")
    func validateFields_allValid_passes() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John Doe"
        vm.email = "john@example.com"
        vm.password = "secure123"
        vm.confirmPassword = "secure123"
        #expect(vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("empty name still fails even if other fields valid")
    func validateFields_emptyName_failsFirst() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = ""
        vm.email = "john@example.com"
        vm.password = "secure123"
        vm.confirmPassword = "secure123"
        #expect(!vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("invalid email still fails even if other fields valid")
    func validateFields_invalidEmail_failsSecond() async {
        let vm = SignUpViewModel(authManager: MockAuthManager())
        vm.name = "John"
        vm.email = "not-an-email"
        vm.password = "secure123"
        vm.confirmPassword = "secure123"
        #expect(!vm.validateFields(name: vm.name, email: vm.email, password: vm.password, confirmPassword: vm.confirmPassword))
    }

    @MainActor
    @Test("handleSubmit success sets successDismissed and calls signUp")
    func handleSubmit_success_setsSuccessDismissed() async {
        let mockAuth = MockAuthManager()
        let vm = SignUpViewModel(authManager: mockAuth)
        vm.name = "John"
        vm.email = "john@example.com"
        vm.password = "secure123"
        vm.confirmPassword = "secure123"

        await vm.handleSubmit()

        #expect(vm.successDismissed == true)
        #expect(vm.errorMessage == nil)
        #expect(mockAuth.signUpCalled == true)
    }

    @MainActor
    @Test("handleSubmit invalid name does not call auth")
    func handleSubmit_invalidName_doesNotCallAuth() async {
        let mockAuth = MockAuthManager()
        let vm = SignUpViewModel(authManager: mockAuth)
        vm.name = ""
        vm.email = "john@example.com"
        vm.password = "secure123"
        vm.confirmPassword = "secure123"

        await vm.handleSubmit()

        #expect(mockAuth.signUpCalled == false)
    }

    @MainActor
    @Test("handleSubmit mismatched passwords does not call auth")
    func handleSubmit_mismatchedPasswords_doesNotCallAuth() async {
        let mockAuth = MockAuthManager()
        let vm = SignUpViewModel(authManager: mockAuth)
        vm.name = "John"
        vm.email = "john@example.com"
        vm.password = "secure123"
        vm.confirmPassword = "other456"

        await vm.handleSubmit()

        #expect(mockAuth.signUpCalled == false)
    }

    @MainActor
    @Test("handleSubmit auth failure sets errorMessage")
    func handleSubmit_authFailure_setsError() async {
        let mockAuth = MockAuthManager()
        mockAuth.shouldSignUpError = NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Email already in use"])
        let vm = SignUpViewModel(authManager: mockAuth)
        vm.name = "John"
        vm.email = "john@example.com"
        vm.password = "secure123"
        vm.confirmPassword = "secure123"

        await vm.handleSubmit()

        #expect(vm.errorMessage == "Email already in use")
        #expect(vm.successDismissed == false)
    }

    @MainActor
    @Test("handleSubmit clears previous error before attempting")
    func handleSubmit_clearsPreviousError() async {
        let mockAuth = MockAuthManager()
        mockAuth.shouldSignUpError = NSError(domain: "Auth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Some error"])
        let vm = SignUpViewModel(authManager: mockAuth)
        vm.name = "John"
        vm.email = "john@example.com"
        vm.password = "secure123"
        vm.confirmPassword = "secure123"
        vm.errorMessage = "Previous error"

        mockAuth.shouldSignUpError = nil
        await vm.handleSubmit()

        #expect(vm.errorMessage == nil)
    }
}
