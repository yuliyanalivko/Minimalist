import Foundation

/// Manages sign-in form state and authentication.
@Observable @MainActor
final class SignInViewModel {
    
    // MARK: - Properties
    
    var email = ""
    var password = ""
    var errorMessage: String?
    var isLoading = false
    
    /// Triggered when authentication succeeds — signals that the auth sheet should dismiss.
    var successDismissed = false
    
    private let authManager: AuthManaging
    
    init(authManager: AuthManaging? = nil) {
        self.authManager = authManager ?? AppConfigurationManager.shared.authManager
    }
    
    // MARK: - Auth (Stage 1)
    
    func handleSubmit() async {
        errorMessage = nil
        
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard isValidEmail(trimmedEmail) && !trimmedPassword.isEmpty else { return }
        
        isLoading = true
        defer {
            isLoading = false
        }
        
        do {
            try await authManager.signIn(
                email: trimmedEmail,
                password: trimmedPassword
            )
            
            successDismissed = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Validation
    
    func validateFields() -> Bool {
        guard isValidEmail(email) else { return false }
        guard !password.isEmpty else { return false }
        return true
    }
    
    func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
}
