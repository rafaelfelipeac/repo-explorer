import Foundation

enum DetailsComposition {
    static func makeRepository(client: GitHubClient) -> any RepositoryDetailsLoading {
        #if DEBUG
            if PagingScenario.current != nil { return PagingSampleDetails() }

            if let scenario = DetailsScenario.current {
                return ScenarioDetailsRepository(scenario: scenario)
            }

            if ProcessInfo.processInfo.arguments.contains("--ui-test-search-sample") {
                return SampleRepositoryDetails()
            }
        #endif

        return GitHubRepositoryDetails(client: client)
    }
}

#if DEBUG
    enum DetailsScenario: String {
        case retry, notFound, slow, rateLimit, invalidURL, openURLFailure, many, offline, resume

        static var current: Self? {
            let prefix = "--ui-test-details="

            return ProcessInfo.processInfo.arguments.first(where: { $0.hasPrefix(prefix) })
                .flatMap { Self(rawValue: String($0.dropFirst(prefix.count))) }
        }
    }

    private actor ScenarioDetailsRepository: RepositoryDetailsLoading {
        let scenario: DetailsScenario

        private var attempts: [Int64: Int] = [:]

        init(scenario: DetailsScenario) { self.scenario = scenario }

        func load(repositoryID: Int64) async throws -> RepositorySummary {
            attempts[repositoryID, default: 0] += 1
            let attempt = attempts[repositoryID]!

            switch scenario {
            case .offline: throw RepositoryFailure.connectivity
            case .notFound: throw RepositoryFailure.http(status: 404)
            case .slow: try await Task.sleep(for: .seconds(60))
            case .resume where attempt == 1: try await Task.sleep(for: .seconds(60))
            case .rateLimit:
                throw RepositoryFailure.rateLimited(retryAt: Date().addingTimeInterval(60))
            case .retry where attempt == 1: throw RepositoryFailure.connectivity
            default: break
            }

            let item =
                scenario == .many
                ? RepositorySummary(
                    id: repositoryID, name: "swift-example-\(repositoryID)", owner: "example",
                    description: nil, language: "Swift", stars: 10, forks: 1, gitHubURL: nil,
                    updatedAt: nil)
                : try await SampleRepositoryDetails().load(repositoryID: repositoryID)

            return RepositorySummary(
                id: item.id, name: item.name, owner: item.owner,
                description: "Details load \(attempt)", language: item.language, stars: item.stars,
                forks: item.forks, gitHubURL: scenario == .invalidURL ? nil : item.gitHubURL,
                updatedAt: item.updatedAt)
        }
    }

    actor ManySampleSearch: RepositorySearch {
        private var requests = 0

        func search(request: SearchRequest, page: Int) async throws -> SearchResult {
            requests += 1

            // A second automatic search would erase the list and fail restoration tests.
            let items =
                requests == 1
                ? (1...30).map { value in
                    RepositorySummary(
                        id: Int64(value), name: "swift-example-\(value)", owner: "example",
                        description: "A sample repository.", language: "Swift", stars: value,
                        forks: 0, gitHubURL: nil, updatedAt: nil)
                } : []

            return SearchResult(repositories: items, incomplete: false)
        }
    }
#endif
