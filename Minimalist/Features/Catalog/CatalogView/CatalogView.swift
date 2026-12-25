import SwiftUI

struct CatalogView: View {
    @State var viewModel: CatalogViewModel
    
    private let authFlow: AuthFlowCoordinator?
    
    init(viewModel: CatalogViewModel, authFlow: AuthFlowCoordinator? = nil) {
        self.viewModel = viewModel
        self.authFlow = authFlow
    }
    
    var body: some View {
        NavigationStack(path: $viewModel.router.path) {
            screen(for: .category)
                .navigationDestination(for: CatalogRoute.self) { route in
                    screen(for: route)
                }
        }
        .environment(viewModel.router)
        .onAppear{
            viewModel.trackCatalogScreen()
        }
    }
    
    @ViewBuilder
    private func screen(for route: CatalogRoute) -> some View {
        switch route {
        case .category:
            CategoryView(viewModel: viewModel.categoryViewModel)
                .navigationTitle(CatalogRoute.category.title)
                .searchableWithDebounce(text: $viewModel.categorySearchText, action: viewModel.logCategorySearchEvent)
            
        case .itemList(_, let id):
            itemListView(id: id)
                .navigationTitle(route.title)
                .searchableWithDebounce(text: $viewModel.itemListSearchText, action: viewModel.logItemListSearchEvent)
                .onAppear {
                    viewModel.logViewItemListEvent()
                }
            
        case .itemDetails(_, let id):
            ItemDetailsView(id: id, cartService: viewModel.cartService, authFlow: authFlow)
                .navigationTitle(route.title)
        }
    }
    
    private func itemListView(id: String) -> some View {
        viewModel.updateItemListViewModel(id: id)
        
        return ItemListView(viewModel: viewModel.itemListViewModel!, authFlow: authFlow)
    }
}

#Preview {
    CatalogView(viewModel: CatalogViewModel(router: .init()))
}
