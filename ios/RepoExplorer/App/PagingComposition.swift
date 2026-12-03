import Foundation

#if DEBUG
    enum PagingScenario: String {
        case normal, retry, rate, limit

        static var current: Self? {
            let prefix = "--ui-test-search-pages="

            return ProcessInfo.processInfo.arguments.first(where: { $0.hasPrefix(prefix) })
                .flatMap { Self(rawValue: String($0.dropFirst(prefix.count))) }
        }
    }

    actor PagingSampleSearch: RepositorySearch {
        let scenario: PagingScenario

        private var secondPageAttempts = 0

        init(scenario: PagingScenario) { self.scenario = scenario }

        func search(request: SearchRequest, page: Int) async throws -> SearchResult {
            try Task.checkCancellation()

            if page == 2 {
                secondPageAttempts += 1

                if scenario == .retry && secondPageAttempts == 1 {
                    throw RepositoryFailure.connectivity
                }

                if scenario == .rate {
                    throw RepositoryFailure.rateLimited(retryAt: Date().addingTimeInterval(60))
                }
            }

            var items = (1...14).map {
                PagingSamples.repository(Int64($0), keyword: request.keyword)
            }

            if let language = request.options.language {
                items = items.filter {
                    $0.language?.caseInsensitiveCompare(language.name) == .orderedSame
                }
            }

            if request.options.sort != .bestMatch { items.reverse() }

            // Small controlled pages exercise UI scrolling; live requests always use 30 items.
            let next = page == 1 && items.count > 8 ? 2 : nil
            let pageItems = page == 1 ? Array(items.prefix(8)) : Array(items.dropFirst(6))

            return SearchResult(
                repositories: pageItems, incomplete: page == 2 && scenario == .retry,
                nextPage: next, limitReached: page == 2 && scenario == .limit)
        }
    }

    struct PagingSampleDetails: RepositoryDetailsLoading {
        func load(repositoryID: Int64) async throws -> RepositorySummary {
            PagingSamples.repository(repositoryID, keyword: "swift")
        }
    }

    private enum PagingSamples {
        static func repository(_ id: Int64, keyword: String) -> RepositorySummary {
            RepositorySummary(
                id: id, name: "\(keyword)-page-\(id)", owner: "example",
                description: "A paginated sample repository.",
                language: id % 2 == 1 ? "Swift" : "Kotlin",
                stars: Int(id) * 10, forks: 2, gitHubURL: nil,
                updatedAt: Date(timeIntervalSince1970: 1_800_000_000 + Double(id)))
        }
    }
#endif
