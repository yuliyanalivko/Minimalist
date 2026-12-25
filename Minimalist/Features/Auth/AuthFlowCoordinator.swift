import SwiftUI

/// Coordinates authentication flows across the app.
/// Passed from ContentView → MainTabView → child views as needed.
@Observable
final class AuthFlowCoordinator {
    
    /// The type of authentication sheet to present, if any.
    var activeSheet: AuthSheet?
    
    /// Present a sign-in flow.
    func presentSignIn() {
        activeSheet = .signIn
    }
    
    /// Present a sign-up flow.
    func presentSignUp() {
        activeSheet = .signUp
    }
    
    /// Dismiss the current auth sheet.
    func dismiss() {
        activeSheet = nil
    }
}

/// Types of authentication sheets that can be presented.
enum AuthSheet: Identifiable {
    case signIn
    case signUp
    
    var id: Int {
        switch self {
        case .signIn: return 1
        case .signUp: return 2
        }
    }
}
