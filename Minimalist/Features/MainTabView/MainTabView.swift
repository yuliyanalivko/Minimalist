import SwiftUI

struct MainTabView: View {
    @Environment(\.scenePhase) var scenePhase

    @State private var viewModel: MainTabViewModel
    @State private var authFlow = AuthFlowCoordinator()
    
    init(authFlow: AuthFlowCoordinator? = nil) {
        self._authFlow = State(initialValue: authFlow ?? AuthFlowCoordinator())
        self._viewModel = State(initialValue: MainTabViewModel())
    }

    var body: some View {
        ZStack {
            mainContent
                .contentMargins(.bottom, viewModel.isKeyboardVisible ? 0 : 100, for: .scrollContent)
            
            VStack {
                Spacer()
                if viewModel.showRoundedTabBar {
                    RoundedTabBarView(viewModel: viewModel)
                } else {
                    FlatTabBarView(viewModel: viewModel)
                }
            }
            .ignoresSafeArea(.keyboard)
        }
        .toast()
        .tint(.AppColor.primary)
        
        // Auth sheet with cross-wired callbacks (fixes issues 3 & 4).
        .sheet(item: $authFlow.activeSheet) { sheet in
            switch sheet {
            case .signIn:
                SignInView(
                    onPresentSignUp: { authFlow.presentSignUp() },
                    onSuccessDismiss: { authFlow.dismiss() }
                )
                
            case .signUp:
                SignUpView(
                    onPresentSignIn: { authFlow.presentSignIn() },
                    onSuccessDismiss: { authFlow.dismiss() }
                )
            }
        }
        
        // Auto-dismiss auth sheet when Firebase sign-in succeeds (fixes issue 4).
        .onChange(of: AppConfigurationManager.shared.authState) { _, state in
            if case .signedIn = state {
                authFlow.dismiss()
            }
        }
        .task {
            await viewModel.loadCartItems()
        }
        .onReceive(viewModel.keyboardPublisher) {
            viewModel.isKeyboardVisible = $0
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background {
                viewModel.scheduleNotification()
            }
            
            if scenePhase == .active {
                viewModel.cancelNotification()
            }
        }
    }
    
    @ViewBuilder
    var mainContent: some View {
        switch viewModel.selectedItemIndex {
        case 0:
            CatalogView(viewModel: viewModel.catalogViewModel)
        case 1:
            FavoritesView(viewModel: viewModel.favoritesViewModel, authFlow: authFlow)
        case 2:
            CartView(viewModel: viewModel.cartViewModel, authFlow: authFlow)
        case 3:
            SettingsView(viewModel: viewModel.settingsViewModel, authFlow: authFlow)
        default:
            Text(viewModel.selectedItem?.title ?? "")
        }
    }
}

#Preview {
    MainTabView()
}
