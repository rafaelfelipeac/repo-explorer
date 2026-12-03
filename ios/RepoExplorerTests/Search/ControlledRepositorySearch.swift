@testable import RepoExplorer

actor ControlledRepositorySearch: RepositorySearch {
    private(set) var requests: [SearchRequest] = []
    private(set) var pages: [Int] = []
    private(set) var queries: [String] = []
    private(set) var cancelledQueries: [String] = []
    private var pending: [Int: CheckedContinuation<SearchResult, any Error>] = [:]
    private var waiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []

    func search(request: SearchRequest, page: Int) async throws -> SearchResult {
        let query = request.keyword
        requests.append(request)
        pages.append(page)
        let index = queries.count
        queries.append(query)
        defer {
            if Task.isCancelled { cancelledQueries.append(query) }
        }

        // Deliberately ignores cancellation until completed by the test. This checks
        // that a misbehaving dependency cannot publish a superseded response.
        return try await withCheckedThrowingContinuation { continuation in
            pending[index] = continuation
            let ready = waiters.filter { $0.count <= queries.count }
            waiters.removeAll { $0.count <= queries.count }
            for waiter in ready { waiter.continuation.resume() }
        }
    }

    func waitForRequests(_ count: Int) async {
        guard queries.count < count else { return }

        await withCheckedContinuation { continuation in
            waiters.append((count, continuation))
        }
    }

    func succeed(
        _ index: Int, with repositories: [RepositorySummary], incomplete: Bool = false,
        nextPage: Int? = nil, limitReached: Bool = false
    ) {
        guard let continuation = pending.removeValue(forKey: index) else {
            preconditionFailure("No pending search at index \(index)")
        }

        continuation.resume(
            returning: SearchResult(
                repositories: repositories, incomplete: incomplete, nextPage: nextPage,
                limitReached: limitReached))
    }

    func fail(_ index: Int, with error: any Error) {
        guard let continuation = pending.removeValue(forKey: index) else {
            preconditionFailure("No pending search at index \(index)")
        }

        continuation.resume(throwing: error)
    }
}

enum SearchTestRepositories {
    static let swift = RepositorySummary(
        id: 100, name: "swift-example", owner: "swift-owner", description: nil,
        language: "Swift", stars: 12, forks: 0, gitHubURL: nil, updatedAt: nil
    )
    static let kotlin = RepositorySummary(
        id: 200, name: "kotlin-example", owner: "kotlin-owner", description: "A repository.",
        language: "Kotlin", stars: 24, forks: 0, gitHubURL: nil, updatedAt: nil
    )
}
