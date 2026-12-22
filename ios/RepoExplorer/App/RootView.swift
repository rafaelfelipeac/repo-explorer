import SwiftUI

@MainActor
struct RootView: View {
    private enum AppTab: Hashable { case search, favorites }

    @State private var viewModel: SearchViewModel
    @State private var favorites: FavoritesViewModel
    @State private var settings: SettingsViewModel
    @State private var selectedTab = AppTab.search
    @State private var searchPath: [AppRoute] = []
    @State private var favoritesPath: [AppRoute] = []

    private let detailsRepository: any RepositoryDetailsLoading
    private let favoritesRepository: any FavoritesRepository

    init(
        searchRepository: any RepositorySearch, detailsRepository: any RepositoryDetailsLoading,
        favoritesRepository: any FavoritesRepository, settingsRepository: any SettingsRepository
    ) {
        _viewModel = State(initialValue: SearchViewModel(repository: searchRepository))
        _favorites = State(initialValue: FavoritesViewModel(repository: favoritesRepository))
        _settings = State(initialValue: SettingsViewModel(repository: settingsRepository))
        self.detailsRepository = detailsRepository
        self.favoritesRepository = favoritesRepository
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Search", systemImage: "magnifyingglass", value: AppTab.search) {
                NavigationStack(path: $searchPath) {
                    search
                        .navigationTitle("Search")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { settingsToolbar(for: $searchPath) }
                        .navigationDestination(for: AppRoute.self, destination: destination)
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
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { settingsToolbar(for: $favoritesPath) }
                    .navigationDestination(for: AppRoute.self, destination: destination)
                }
            }
        }
        .preferredColorScheme(settings.state.theme.colorScheme)
        .task {
            favorites.load()
            await settings.load()
        }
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

    private func settingsToolbar(for path: Binding<[AppRoute]>) -> some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                path.wrappedValue.append(.settings)
            } label: {
                Label("Settings", systemImage: "gearshape")
                    .labelStyle(.iconOnly)
            }
            .accessibilityIdentifier("settings.open")
        }
    }

    @ViewBuilder
    private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .repositoryDetails(let id):
            DetailsDestination(
                repositoryID: id, repository: detailsRepository,
                favoritesRepository: favoritesRepository, favorites: favorites)

        case .settings:
            SettingsScreen(
                state: settings.state, onSelect: settings.select, onRetryLoad: settings.load,
                onRetrySave: settings.retrySave)
        }
    }
}

#Preview {
    RootView(
        searchRepository: SampleRepositorySearch(), detailsRepository: SampleRepositoryDetails(),
        favoritesRepository: SwiftDataFavoritesRepository(makeContainer: {
            try FavoritesComposition.makeMemoryContainer()
        }),
        settingsRepository: FileSettingsRepository(
            fileURL: URL.temporaryDirectory.appending(path: UUID().uuidString)))
}
