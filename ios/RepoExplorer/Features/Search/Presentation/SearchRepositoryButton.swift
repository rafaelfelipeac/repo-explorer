import SwiftUI

@MainActor
struct SearchRepositoryButton: View {
    let repository: RepositorySummary
    let favorite: RepositoryFavoriteState
    let onSetFavorite: @MainActor @Sendable (RepositorySummary, Bool) -> Void
    let onRetryFavorites: @MainActor @Sendable () -> Void
    let pageRequest: SearchPageRequest?
    let shouldPrefetch: Bool
    let searchVisible: Bool
    let onSelect: @MainActor @Sendable (Int64) -> Void
    let onLoadPage: @MainActor @Sendable (SearchPageRequest) -> Void

    @State private var visible = false

    var body: some View {
        RepositoryCard(
            repository: repository, favorite: favorite, onSelect: onSelect,
            onSetFavorite: onSetFavorite, onRetryFavorites: onRetryFavorites
        )
        .onScrollVisibilityChange(threshold: 0.01) { value in
            visible = value

            loadIfNeeded()
        }

        .onChange(of: pageRequest) { _, _ in loadIfNeeded() }

        .onChange(of: searchVisible) { _, _ in loadIfNeeded() }
    }

    private func loadIfNeeded() {
        guard visible, searchVisible, shouldPrefetch, let pageRequest else { return }

        onLoadPage(pageRequest)
    }
}
