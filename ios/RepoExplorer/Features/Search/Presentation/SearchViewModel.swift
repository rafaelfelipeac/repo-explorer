import Foundation
import Observation

@MainActor
@Observable
final class SearchViewModel {
    private(set) var state = SearchUiState()

    @ObservationIgnored private let repository: any RepositorySearch
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var requestID = 0
    @ObservationIgnored private var cooldown: Date?

    init(repository: any RepositorySearch, now: @escaping @Sendable () -> Date = { Date() }) {
        self.repository = repository
        self.now = now
    }

    deinit { searchTask?.cancel() }

    func editQuery(_ query: String) {
        state.query = query
        state.queryRequired = false
    }

    @discardableResult
    func changeSort(_ sort: SearchSort) -> Task<Void, Never>? {
        var options = state.options
        options.sort = sort

        return changeOptions(options)
    }

    @discardableResult
    func changeLanguage(_ language: SearchLanguage?) -> Task<Void, Never>? {
        var options = state.options
        options.language = language

        return changeOptions(options)
    }

    private func changeOptions(_ options: SearchOptions) -> Task<Void, Never>? {
        guard options != state.options else { return nil }

        state.options = options

        guard let submitted = state.status.request else { return nil }

        return search(SearchRequest(keyword: submitted.keyword, options: options))
    }

    @discardableResult
    func submit() -> Task<Void, Never>? {
        let request = state.draftRequest

        guard !request.keyword.isEmpty else {
            state.queryRequired = true
            return nil
        }

        return search(request)
    }

    @discardableResult
    func loadNextPage(_ expected: SearchPageRequest) -> Task<Void, Never>? {
        guard state.nextPageRequest == expected, case .results(let results) = state.status,
            activeCooldown == nil
        else { return nil }

        return requestPage(expected.request, page: expected.page, previous: results)
    }

    @discardableResult
    func retry() -> Task<Void, Never>? {
        switch state.status {
        case .failure(let request, _): return search(request)
        case .results(let results):
            guard case .failure(let page, _) = results.pagination, activeCooldown == nil else {
                return nil
            }

            return requestPage(results.request, page: page, previous: results)
        default: return nil
        }
    }

    func cancelSearch() {
        requestID += 1
        searchTask?.cancel()
        searchTask = nil

        if case .loading = state.status {
            state.status = .idle
        } else if case .results(var results) = state.status,
            case .loading(let page) = results.pagination
        {
            results.pagination = .available(page: page)
            state.status = .results(results)
        }
    }

    private var activeCooldown: Date? { cooldown.flatMap { $0 > now() ? $0 : nil } }

    private func search(_ request: SearchRequest) -> Task<Void, Never>? {
        guard state.status != .loading(request: request) else { return nil }

        searchTask?.cancel()
        searchTask = nil
        requestID += 1

        state.generation += 1
        state.options = request.options
        state.queryRequired = false

        if let date = activeCooldown {
            state.status = .failure(request: request, failure: .rateLimited(retryAt: date))
            return nil
        }

        return requestPage(request, page: 1, previous: nil)
    }

    private func requestPage(_ request: SearchRequest, page: Int, previous: SearchResults?) -> Task<
        Void, Never
    > {
        searchTask?.cancel()
        requestID += 1
        let currentID = requestID

        if var results = previous {
            results.pagination = .loading(page: page)
            state.status = .results(results)
        } else {
            state.status = .loading(request: request)
        }

        let task = Task { [weak self, repository] in
            do {
                let result = try await repository.search(request: request, page: page)

                try Task.checkCancellation()
                guard let self, self.requestID == currentID else { return }

                var ids: Set<Int64> = []
                let repositories = ((previous?.repositories ?? []) + result.repositories).filter {
                    ids.insert($0.id).inserted
                }

                let incomplete = (previous?.incomplete ?? false) || result.incomplete
                let pagination: SearchPagination =
                    result.nextPage.map { .available(page: $0) }
                    ?? (result.limitReached ? .limitReached : .end)

                self.state.status =
                    repositories.isEmpty
                    ? .empty(request: request, incomplete: incomplete)
                    : .results(
                        SearchResults(
                            request: request, repositories: repositories, incomplete: incomplete,
                            pagination: pagination))

                self.searchTask = nil
            } catch {
                guard let self, self.requestID == currentID else { return }

                self.searchTask = nil

                if Task.isCancelled || error is CancellationError {
                    if var results = previous {
                        results.pagination = .available(page: page)
                        self.state.status = .results(results)
                    } else {
                        self.state.status = .idle
                    }

                    return
                }

                let failure = (error as? RepositoryFailure) ?? .unexpected

                if case .rateLimited(let date) = failure {
                    self.cooldown = max(self.cooldown ?? date, date)
                }

                if var results = previous {
                    results.pagination = .failure(page: page, failure: failure)
                    self.state.status = .results(results)
                } else {
                    self.state.status = .failure(request: request, failure: failure)
                }
            }
        }

        searchTask = task

        return task
    }
}
