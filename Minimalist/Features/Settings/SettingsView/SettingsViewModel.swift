import SwiftUI

@Observable
class SettingsViewModel: RoutableViewModel<SettingsRouter> {
    
    var onSignInTapped: (() -> Void)?
    
    init(router: SettingsRouter, onSignInTapped: (() -> Void)? = nil) {
        self.onSignInTapped = onSignInTapped
        super.init(router: router)
    }
    
    /// Whether the user is currently signed in.
    var isAuthenticated: Bool {
        AppConfigurationManager.shared.authManager.isAuthenticated
    }
    
    /// The email of the current user, or `nil` if not signed in.
    var userEmail: String? {
        guard case .signedIn(let user) = AppConfigurationManager.shared.authState else {
            return nil
        }
        return user.email
    }
    
    /// Sign out the current user.
    func signOut() {
        Task { @MainActor in
            do {
                try await AppConfigurationManager.shared.signOut()
                showToast(message: "Signed out", style: .info)
            } catch {
                showToast(message: error.localizedDescription, style: .error)
            }
        }
    }
    
    /// Present the sign-in flow.
    func presentSignIn() {
        onSignInTapped?()
    }
}
