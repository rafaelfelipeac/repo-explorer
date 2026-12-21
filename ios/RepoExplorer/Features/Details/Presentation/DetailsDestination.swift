import SwiftUI

@MainActor
struct DetailsDestination: View {
    @State private var viewModel: DetailsViewModel
    let favorites: FavoritesViewModel

    init(
        repositoryID: Int64, repository: any RepositoryDetailsLoading,
        favoritesRepository: any FavoritesRepository, favorites: FavoritesViewModel
    ) {
        _viewModel = State(
            initialValue: DetailsViewModel(
                repositoryID: repositoryID, repository: repository, favorites: favoritesRepository))
        self.favorites = favorites
    }

    var body: some View {
        DetailsScreen(
            state: viewModel.state, onRetry: { viewModel.retry() },
            favorite: favorites.state.favorite(for: viewModel.repositoryID),
            onRetryFavorites: favorites.retryLoading
        )
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            if case .loaded(let repository, _) = viewModel.state {
                ToolbarItem(placement: .topBarTrailing) {
                    RepositoryFavoriteButton(
                        repository: repository,
                        state: favorites.state.favorite(for: repository.id)
                    ) { favorites.setSaved(repository, saved: $0) }
                }
            }
        }
        .task { viewModel.load() }
        // Loading is destination-scoped; favorite writes belong to the shared owner.
        .onDisappear { viewModel.cancelLoading() }
    }
}
