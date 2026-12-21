import SwiftUI

@MainActor
struct RootView: View {
    private enum AppTab: Hashable { case search, favorites }

    @State private var viewModel: SearchViewModel
    @State private var favorites: FavoritesViewModel
    @State private var selectedTab = AppTab.search
    @State private var searchPath: [AppRoute] = []
    @State private var favoritesPath: [AppRoute] = []

    private let detailsRepository: any RepositoryDetailsLoading
    private let favoritesRepository: any FavoritesRepository

    init(
        searchRepository: any RepositorySearch, detailsRepository: any RepositoryDetailsLoading,
        favoritesRepository: any FavoritesRepository
    ) {
        _viewModel = State(initialValue: SearchViewModel(repository: searchRepository))
        _favorites = State(initialValue: FavoritesViewModel(repository: favoritesRepository))
        self.detailsRepository = detailsRepository
        self.favoritesRepository = favoritesRepository
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Search", systemImage: "magnifyingglass", value: AppTab.search) {
                NavigationStack(path: $searchPath) {
                    search
                        .navigationTitle("Search")
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationDestination(for: AppRoute.self, destination: details)
                }
            }

            Tab("Favorites", systemImage: "star", value: AppTab.favorites) {
                NavigationStack(path: $favoritesPath) {
                    FavoritesScreen(
                        state: favorites.state,
                        onSelect: { favoritesPath.append(.repositoryDetails(id: $0)) },
                        onSetFavorite: { favorites.setSaved($0, saved: $1) },
                        onRetry: favorites.retryLoading
                    )
                    .navigationTitle("Favorites")
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: AppRoute.self, destination: details)
                }
            }
        }
        .task { favorites.load() }
        // Tab changes and pushed destinations keep the feature owners alive.
        .onDisappear { viewModel.cancelSearch() }
    }

    private var search: some View {
        SearchScreen(
            state: viewModel.state,
            query: Binding(get: { viewModel.state.query }, set: viewModel.editQuery),
            onSubmit: { viewModel.submit() }, onRetry: { viewModel.retry() },
            onSelectRepository: { searchPath.append(.repositoryDetails(id: $0)) },
            onSort: { viewModel.changeSort($0) },
            onLanguage: { viewModel.changeLanguage($0) },
            onLoadPage: {
                guard selectedTab == .search, searchPath.isEmpty else { return }

                viewModel.loadNextPage($0)
            }, favorites: favorites.state,
            onSetFavorite: { favorites.setSaved($0, saved: $1) },
            onRetryFavorites: favorites.retryLoading)
    }

    @ViewBuilder
    private func details(_ route: AppRoute) -> some View {
        switch route {
        case .repositoryDetails(let id):
            DetailsDestination(
                repositoryID: id, repository: detailsRepository,
                favoritesRepository: favoritesRepository, favorites: favorites)
        }
    }
}

#Preview {
    RootView(
        searchRepository: SampleRepositorySearch(), detailsRepository: SampleRepositoryDetails(),
        favoritesRepository: SwiftDataFavoritesRepository(makeContainer: {
            try FavoritesComposition.makeMemoryContainer()
        }))
}
