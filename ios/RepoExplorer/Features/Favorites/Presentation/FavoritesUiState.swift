struct FavoritesUiState: Equatable {
    var content = FavoritesContent.loading
    var pendingIDs: Set<Int64> = []
    var failedIDs: Set<Int64> = []

    func favorite(for id: Int64) -> RepositoryFavoriteState {
        switch content {
        case .loading: .loading
        case .readFailed: .unavailable
        case .ready(let repositories):
            .ready(
                saved: repositories.contains { $0.id == id },
                pending: pendingIDs.contains(id), failed: failedIDs.contains(id))
        }
    }
}

enum FavoritesContent: Equatable {
    case loading
    case ready([RepositorySummary])
    case readFailed
}
