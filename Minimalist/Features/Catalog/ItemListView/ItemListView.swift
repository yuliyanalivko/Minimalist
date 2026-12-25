import SwiftUI

struct ItemListView: View {
    @State var viewModel: ItemListViewModel
    
    private let authFlow: AuthFlowCoordinator?
    
    init(viewModel: ItemListViewModel, authFlow: AuthFlowCoordinator? = nil) {
        self.viewModel = viewModel
        self.authFlow = authFlow
    }
    
    var body: some View {
        List {
            ForEach(viewModel.displayedItems, id: \.id) { item in
                ItemView(
                    item: item,
                    actions: {
                        if AppConfigurationManager.isAuthenticated() {
                            Button {
                                Task {
                                    await viewModel.toggleFavorite(item)
                                }
                            } label: {
                                Image.heart
                                    .font(.AppFont.icon)
                                    .padding(.leading, 4)
                                    .foregroundStyle(item.isFavorited ? Color.AppColor.primary : Color.AppColor.backgroundSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                )
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 10, trailing: 0))
                .onTapGesture {
                    viewModel.handleItemClick(item: item)
                }
            }
        }
        .sheet(item: $viewModel.activeSheet) { sheet in
            switch sheet {
            case .sort:
                if let sortBySheetViewModel = viewModel.sortBySheetViewModel {
                    SortBySheetView(viewModel: sortBySheetViewModel)
                }
                
            case .filter:
                if let filterBySheetViewModel = viewModel.filterBySheetViewModel {
                    FilterBySheetView(viewModel: filterBySheetViewModel)
                }
            }
        }
        .overlay(
            Group {
                switch viewModel.state {
                case .emptySearch:
                    ContentUnavailableView.search
                    
                case .loading:
                    ProgressView()
                    
                case .empty:
                    NoDataView()
                    
                case .emptyFilter:
                    ContentUnavailableView {
                        Label("No mathing results", systemImage: "line.3.horizontal.decrease")
                    } description: {
                        Text("Clear the filter and sorting and try again.")
                    }
                    
                default:
                    EmptyView()
                }
            }
                .tabBarAwareCentering()
        )
        .listStyle(.plain)
        .verticalScreenSpacing()
        .toolbar {
            Button(action: viewModel.triggerSortBySheet) {
                Image.sort
            }
            Button(action: viewModel.triggerFilterSheet) {
                Image.filter
            }
        }
        .task {
            await viewModel.fetchItems()
        }
        // Re-fetch when the identity changes so `isFavorited` / `isAddedToCart` never keep
        // showing the previous account's state (e.g. a forced sign-out while this screen
        // stays on screen, where `.task` would not re-run).
        .onChange(of: AppConfigurationManager.shared.authState) { _, _ in
            Task {
                await viewModel.fetchItems()
            }
        }
        .refreshable {
            await viewModel.fetchItems()
        }
    }
}

#Preview {
    ItemListView(viewModel: ItemListViewModel(categoryId: "1", router: CatalogRouter()))
}
