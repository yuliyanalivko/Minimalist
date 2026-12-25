import SwiftUI
import SwiftData

struct ContentView: View {
    
    @State private var viewModel = AppViewModel()
    
    private var configurationManager: AppConfigurationManager = AppConfigurationManager.shared
    
    var body: some View {
        if configurationManager.isInitialized && viewModel.isStarted {
            MainTabView(authFlow: AuthFlowCoordinator())
        } else {
            HomeView(viewModel: viewModel, showStartButton: configurationManager.isInitialized)
        }
    }
}

#Preview {
    ContentView()
}
