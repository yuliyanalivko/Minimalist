import Foundation

/// Manages sign-up form state and validation.
@Observable @MainActor
final class SignUpViewModel {
    
    // MARK: - Properties
    
    var name = ""
    var email = ""
    var password = ""
    var confirmPassword = ""
    var errorMessage: String?
    var isLoading = false
    
    /// Triggered when authentication succeeds — signals that the auth sheet should dismiss.
    var successDismissed = false
    
    private let authManager: AuthManaging
    
    init(authManager: AuthManaging? = nil) {
        self.authManager = authManager ?? AppConfigurationManager.shared.authManager
    }
        
    func handleSubmit() async {
        errorMessage = nil
        
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedConfirmPassword = confirmPassword.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard validateFields(name: trimmedName, email: trimmedEmail, password: trimmedPassword, confirmPassword: trimmedConfirmPassword) else { return }
        
        isLoading = true
        defer {
            isLoading = false
        }
        
        do {
            try await authManager.signUp(
                email: trimmedEmail,
                password: trimmedPassword,
                name: trimmedName
            )
            
            successDismissed = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Validation
    
    func validateFields(name: String, email: String, password: String, confirmPassword: String) -> Bool {
        guard name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else { return false }
        guard isValidEmail(email) else { return false }
        guard password.count >= 6 else { return false }
        guard password == confirmPassword else { return false }
        return true
    }
    
    func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
}
