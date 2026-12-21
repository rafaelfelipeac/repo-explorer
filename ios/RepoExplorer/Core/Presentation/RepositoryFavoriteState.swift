enum RepositoryFavoriteState: Equatable {
    case loading
    case unavailable
    case ready(saved: Bool, pending: Bool, failed: Bool)
}
