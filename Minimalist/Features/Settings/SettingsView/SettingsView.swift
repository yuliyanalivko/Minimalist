import SwiftUI

struct SettingsView: View {
    @State var viewModel: SettingsViewModel
    
    private let authFlow: AuthFlowCoordinator?
    
    init(viewModel: SettingsViewModel, authFlow: AuthFlowCoordinator? = nil) {
        self.viewModel = viewModel
        self.authFlow = authFlow
        // Wire the sign-in callback to MainTabView's sheet state
        let authFlowToPresent = authFlow
        viewModel.onSignInTapped = { authFlowToPresent?.presentSignIn() }
    }
    
    var body: some View {
        NavigationStack(path: $viewModel.router.path) {
            screen(for: .settings)
                .navigationDestination(for: SettingsRoute.self) { route in
                    screen(for: route)
                }
        }
    }
    
    @ViewBuilder
    private func screen(for route: SettingsRoute) -> some View {
        switch route {
        case .settings:
            settings()
                .navigationTitle(SettingsRoute.settings.title)
            
        case .devTools:
            DeveloperToolsView()
                .navigationTitle(SettingsRoute.devTools.title)
            
        case .storage:
            DataAndStorageView()
                .navigationTitle(SettingsRoute.storage.title)
                
        case .signIn:
            EmptyView()
        }
    }
    
    @ViewBuilder
    private func settings() -> some View {
        List {
            if viewModel.isAuthenticated {
                Section("Account") {
                    if let name = viewModel.userName {
                        HStack {
                            Text("Hi, \(name)")
                                .font(.AppFont.body)
                                .foregroundStyle(Color.AppColor.textPrimary)

                            Spacer()
                        }
                    }

                    HStack {
                        Label(
                            viewModel.userEmail ?? "", 
                            systemImage: "person.circle.fill"
                        )
                        .font(.AppFont.body)
                        .foregroundStyle(Color.AppColor.textPrimary)
                        
                        Spacer()
                        
                        Text("Signed in")
                            .font(.AppFont.caption)
                            .foregroundStyle(Color.AppColor.primary)
                    }
                    
                    Button("Sign Out", role: .destructive) {
                        viewModel.signOut()
                    }
                }
            } else {
                Section("Account") {
                    Button { viewModel.presentSignIn() }
                    label: {
                        Label("Sign In", systemImage: "person.crop.circle.badge.plus")
                            .foregroundStyle(Color.AppColor.primary)
                    }
                }
            }
            
            Section("Data & Storage") {
                NavigationLink(value: SettingsRoute.storage) {
                    Label {
                        Text(SettingsRoute.storage.title)
                    } icon: {
                        Image.internaldrive
                            .foregroundStyle(Color.AppColor.primary)
                    }
                }
            }
            
#if DEBUG
            Section("Developer") {
                NavigationLink(value: SettingsRoute.devTools) {
                    Label {
                        Text(SettingsRoute.devTools.title)
                    } icon: {
                        Image.hammer
                            .foregroundStyle(Color.AppColor.primary)
                    }
                }
            }
#endif
        }
        .verticalScreenSpacing()
    }
}

#Preview {
    SettingsView(viewModel: SettingsViewModel(router: .init()), authFlow: nil)
}
