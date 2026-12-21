import Observation

@MainActor
@Observable
final class DetailsViewModel {
    private(set) var state = DetailsUiState.loading
    let repositoryID: Int64

    @ObservationIgnored private let repository: any RepositoryDetailsLoading
    @ObservationIgnored private let favorites: (any FavoritesRepository)?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var requestID = 0
    @ObservationIgnored private var hasLoaded = false

    init(
        repositoryID: Int64, repository: any RepositoryDetailsLoading,
        favorites: (any FavoritesRepository)? = nil
    ) {
        self.repositoryID = repositoryID
        self.repository = repository
        self.favorites = favorites
    }

    deinit { task?.cancel() }

    @discardableResult
    func load() -> Task<Void, Never>? {
        guard !hasLoaded, task == nil else { return nil }

        hasLoaded = true

        return start()
    }

    @discardableResult
    func retry() -> Task<Void, Never>? {
        guard state.canRetry, task == nil else { return nil }

        return start()
    }

    func cancelLoading() {
        requestID += 1
        task?.cancel()
        task = nil

        if state == .loading { hasLoaded = false }
    }

    private func start() -> Task<Void, Never> {
        requestID += 1
        let current = requestID

        state = .loading

        let request = Task { [weak self, repository, repositoryID, favorites] in
            do {
                let result = try await repository.load(repositoryID: repositoryID)

                try Task.checkCancellation()
                guard let self, self.requestID == current else { return }

                guard result.id == repositoryID else {
                    self.state = .failure(.invalidResponse)

                    self.task = nil
                    return
                }

                self.state = .loaded(result)

                self.task = nil
            } catch {
                let failure = (error as? RepositoryFailure) ?? .unexpected
                var snapshot: RepositorySummary?

                if !Task.isCancelled && !(error is CancellationError),
                    failure == .connectivity || failure == .timeout, let favorites
                {
                    snapshot = try? await favorites.savedSnapshot(repositoryID: repositoryID)
                }

                guard let self, self.requestID == current else { return }

                self.task = nil

                if Task.isCancelled || error is CancellationError {
                    self.hasLoaded = false
                } else if let snapshot, snapshot.id == repositoryID {
                    self.state = .loaded(snapshot, source: .saved)
                } else if failure == .http(status: 404) {
                    self.state = .notFound
                } else {
                    self.state = .failure(failure)
                }
            }
        }

        task = request

        return request
    }
}
