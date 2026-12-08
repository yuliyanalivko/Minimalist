import SwiftUI

enum SettingsRoute: Routable {
    case settings
    case storage
    case devTools
    case signIn
    
    var title: String {
        switch self {
        case .settings:
            "Settings"
            
        case .devTools:
            "Developer tools"
            
        case .storage:
            "Data and Storage"
            
        case .signIn:
            "Sign in"
        }
    }
}
