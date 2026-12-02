import Observation

@MainActor
@Observable
final class SearchViewModel {
    private(set) var state = SearchUiState()

    @ObservationIgnored private let repository: any RepositorySearch
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var requestID = 0

    init(repository: any RepositorySearch) {
        self.repository = repository
    }

    deinit {
        searchTask?.cancel()
    }

    func editQuery(_ query: String) {
        state.query = query
        state.queryRequired = false
    }

    @discardableResult
    func submit() -> Task<Void, Never>? {
        let query = state.trimmedQuery
        guard !query.isEmpty else {
            state.queryRequired = true
            return nil
        }
        guard !state.isSubmittingDraft else { return nil }
        return search(query: query)
    }

    @discardableResult
    func retry() -> Task<Void, Never>? {
        guard case .failure(let query, _) = state.status else { return nil }
        return search(query: query)
    }

    func cancelSearch() {
        requestID += 1
        searchTask?.cancel()
        searchTask = nil
        if case .loading = state.status {
            state.status = .idle
        }
    }

    private func search(query: String) -> Task<Void, Never> {
        searchTask?.cancel()
        requestID += 1
        let currentRequestID = requestID
        state.queryRequired = false
        state.status = .loading(query: query)

        // Do not retain the screen's model across a repository suspension.
        let task = Task { [weak self, repository] in
            do {
                let result = try await repository.search(query: query)
                try Task.checkCancellation()
                guard let self, self.requestID == currentRequestID else { return }
                self.state.status =
                    result.repositories.isEmpty
                    ? .empty(query: query, incomplete: result.incomplete)
                    : .results(
                        query: query, repositories: result.repositories,
                        incomplete: result.incomplete
                    )
                self.searchTask = nil
            } catch {
                guard let self, self.requestID == currentRequestID else { return }
                self.searchTask = nil
                if Task.isCancelled || error is CancellationError {
                    self.state.status = .idle
                } else {
                    self.state.status = .failure(
                        query: query, failure: (error as? RepositoryFailure) ?? .unexpected
                    )
                }
            }
        }
        searchTask = task
        return task
    }
}
