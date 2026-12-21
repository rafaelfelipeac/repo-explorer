import Foundation

enum SearchComposition {
    static func makeRepository(client: GitHubClient) -> any RepositorySearch {
        #if DEBUG
            if let scenario = PagingScenario.current {
                return PagingSampleSearch(scenario: scenario)
            }

            let arguments = ProcessInfo.processInfo.arguments

            if arguments.contains("--ui-test-search-delayed") { return DelayedSampleSearch() }

            if arguments.contains("--ui-test-search-retry") { return RetrySampleRepositorySearch() }

            if arguments.contains("--ui-test-search-incomplete") {
                return IncompleteSampleRepositorySearch()
            }

            if arguments.contains("--ui-test-search-rate-limit-expiry") {
                return RateLimitedSampleSearch(cooldown: 5)
            }

            if arguments.contains("--ui-test-search-rate-limit") {
                return RateLimitedSampleSearch()
            }

            if arguments.contains("--ui-test-search-sample") {
                return SampleRepositorySearch(delay: .zero)
            }
        #endif

        return GitHubSearchRepository(client: client)
    }
}

#if DEBUG
    private actor DelayedSampleSearch: RepositorySearch {
        private var requests = 0

        func search(request: SearchRequest, page: Int) async throws -> SearchResult {
            requests += 1
            guard requests == 1 else { throw RepositoryFailure.unexpected }

            return try await SampleRepositorySearch(delay: .seconds(8)).search(
                request: request, page: page)
        }
    }

    // Controlled repositories keep UI automation offline. Normal Debug and Release use GitHub.
    private actor RetrySampleRepositorySearch: RepositorySearch {
        private var attempts = 0

        func search(request: SearchRequest, page: Int) async throws -> SearchResult {
            attempts += 1

            if attempts == 1 { throw RepositoryFailure.connectivity }

            return try await SampleRepositorySearch(delay: .zero).search(
                request: request, page: page)
        }
    }

    private struct IncompleteSampleRepositorySearch: RepositorySearch {
        func search(request: SearchRequest, page: Int) async throws -> SearchResult {
            let result = try await SampleRepositorySearch(delay: .zero).search(
                request: request, page: page)

            return SearchResult(repositories: result.repositories, incomplete: true)
        }
    }

    private actor RateLimitedSampleSearch: RepositorySearch {
        private let cooldown: TimeInterval
        private var retryAt: Date?

        init(cooldown: TimeInterval = 60) { self.cooldown = cooldown }

        func search(request: SearchRequest, page: Int) async throws -> SearchResult {
            let deadline = retryAt ?? Date().addingTimeInterval(cooldown)
            retryAt = deadline

            if deadline > Date() { throw RepositoryFailure.rateLimited(retryAt: deadline) }

            return try await SampleRepositorySearch(delay: .zero).search(
                request: request, page: page)
        }
    }
#endif
