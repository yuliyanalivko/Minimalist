import SwiftUI

struct FavoritesView: View {
    @State var viewModel: FavoritesViewModel
    
    private let authFlow: AuthFlowCoordinator?

    init(viewModel: FavoritesViewModel, authFlow: AuthFlowCoordinator?) {
        self.viewModel = viewModel
        self.authFlow = authFlow
    }
    
    var body: some View {
        NavigationStack(path: $viewModel.router.path) {
            mainContent
                .navigationTitle(FavoritesRoute.favorites.title)
                .navigationDestination(for: FavoritesRoute.self) { route in
                    screen(for: route)
                }
        }
        .onAppear {
            viewModel.trackFavoritesScreen()
        }
    }
    
    @ViewBuilder
    private var mainContent: some View {
        if AppConfigurationManager.isAuthenticated() {
            FavoriteListView(viewModel: viewModel.favoriteListViewModel)
                .searchableWithDebounce(text: $viewModel.favoriteListViewModel.searchText, action: viewModel.logFavoriteListSearchEvent)
        } else {
            AuthRequiredPromptView(
                title: "Sign in required",
                message: "Save your favorite items by signing in.",
                actionLabel: "Sign In"
            ) {
                authFlow?.presentSignIn()
            }
            .tabBarAwareCentering()
        }
    }
    
    @ViewBuilder
    private func screen(for route: FavoritesRoute) -> some View {
        switch route {
        case .favorites:
            FavoriteListView(viewModel: viewModel.favoriteListViewModel)
                .searchableWithDebounce(text: $viewModel.favoriteListViewModel.searchText, action: viewModel.logFavoriteListSearchEvent)
            
        case .itemDetails(_, let id):
            ItemDetailsView(id: id, cartService: viewModel.cartService, authFlow: authFlow)
                .navigationTitle(route.title)
        }
    }
}

#Preview {
    FavoritesView(viewModel: FavoritesViewModel(router: .init()), authFlow: nil)
}
