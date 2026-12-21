import SwiftUI

struct FavoritesScreen: View {
    let state: FavoritesUiState
    let onSelect: @MainActor @Sendable (Int64) -> Void
    let onSetFavorite: @MainActor @Sendable (RepositorySummary, Bool) -> Void
    let onRetry: @MainActor @Sendable () -> Void

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppLayout.large) {
                Text("Favorites")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("favorites.title")

                switch state.content {
                case .loading:
                    ProgressView("Loading favorites…")
                        .accessibilityIdentifier("favorites.loading")

                case .readFailed:
                    Text("Couldn’t load favorites.")
                        .accessibilityIdentifier("favorites.error")
                    Button("Retry", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("favorites.retry")

                case .ready(let items):
                    if items.isEmpty {
                        Text(
                            "No favorites yet. Tap a repository’s star to save it for offline access."
                        )
                        .accessibilityIdentifier("favorites.empty")
                    }

                    ForEach(items) { repository in
                        RepositoryCard(
                            repository: repository, favorite: state.favorite(for: repository.id),
                            onSelect: onSelect, onSetFavorite: onSetFavorite,
                            onRetryFavorites: onRetry)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppLayout.screenPadding)
        }
        .accessibilityIdentifier("favorites.scroll")
    }
}
