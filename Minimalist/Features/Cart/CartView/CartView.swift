import SwiftUI

struct CartView: View {
    @State var viewModel: CartViewModel
    
    private let authFlow: AuthFlowCoordinator?
    
    init(viewModel: CartViewModel, authFlow: AuthFlowCoordinator?) {
        self.viewModel = viewModel
        self.authFlow = authFlow
    }
    
    var body: some View {
        NavigationStack(path: $viewModel.router.path) {
            screen(for: .cart)
                .navigationDestination(for: CartRoute.self) { route in
                    screen(for: route)
                }
        }
        .onAppear{
            viewModel.trackCartScreen()
        }
    }
    
    @ViewBuilder
    private func screen(for route: CartRoute) -> some View {
        switch route {
        case .cart:
            CartListView(viewModel: viewModel.cartListViewModel, authFlow: authFlow)
                .navigationTitle(CartRoute.cart.title)
                .searchableWithDebounce(text: $viewModel.cartListViewModel.searchText, action: viewModel.logCartListSearchEvent)
            
        case .itemDetails(_, let id):
            ItemDetailsView(id: id, cartService: viewModel.cartService, authFlow: authFlow)
                .navigationTitle(route.title)
            
        case .checkout(let items):
            checkoutView(items: items)
                .navigationTitle(route.title)
        }
    }
    
    private func checkoutView(items: [Item]) -> some View {
        viewModel.updateCheckoutViewModel(items: items)
        
        return CheckoutView(viewModel: viewModel.checkoutViewModel!)
    }
}

#Preview {
    CartView(viewModel: CartViewModel(router: .init(), cartService: CartService()), authFlow: nil)
}
