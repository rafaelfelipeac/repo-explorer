import Foundation
import Testing

@testable import RepoExplorer

@Suite("ID-based GitHub Details", .timeLimit(.minutes(1)))
struct GitHubRepositoryDetailsTests {
    @Test
    func requestsOnlyTheIDAndMapsSharedMetadata() async throws {
        var item = GitHubJSON.repository

        item["updated_at"] = "2027-01-15T08:00:00Z"
        item["description"] = "Repository metadata."
        item["language"] = "Swift"
        let data = try JSONSerialization.data(withJSONObject: item)
        let network = StubGitHubNetwork { _ in .http(200, data: data) }
        let repository = GitHubRepositoryDetails(
            client: GitHubClient(session: network.session, baseURL: network.baseURL))

        let result = try await repository.load(repositoryID: 123)

        #expect(result == DetailsFixtures.item)
        let request = try #require(network.state.requests.first)
        #expect(request.url?.path == "/repositories/123")
        #expect(request.url?.query == nil)
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "X-GitHub-Api-Version") == "2026-03-10")
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/vnd.github+json")
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "RepoExplorer-iOS")
    }

    @Test(arguments: ["mismatch", "name", "forks", "urlMissing", "malformed"])
    func rejectsInvalidRequiredMetadata(scenario: String) async throws {
        var item = GitHubJSON.repository
        switch scenario {
        case "mismatch": item["id"] = 456
        case "name": item["name"] = " "
        case "forks": item["forks_count"] = -1
        case "urlMissing": item.removeValue(forKey: "html_url")
        default: break
        }

        let data =
            scenario == "malformed"
            ? Data("broken".utf8) : try JSONSerialization.data(withJSONObject: item)
        let network = StubGitHubNetwork { _ in .http(200, data: data) }
        let repository = GitHubRepositoryDetails(
            client: GitHubClient(session: network.session, baseURL: network.baseURL))

        await #expect(throws: RepositoryFailure.invalidResponse) {
            try await repository.load(repositoryID: 123)
        }
    }

    @Test(arguments: ["absent", "null", "invalid", "wrongType", "fractional"])
    func toleratesOptionalDateAndUnusableLinks(scenario: String) async throws {
        var item = GitHubJSON.repository

        item["html_url"] = "https://malicious.example/example/swift-example"
        switch scenario {
        case "null": item["updated_at"] = NSNull()
        case "invalid": item["updated_at"] = "not a date"
        case "wrongType": item["updated_at"] = 42
        case "fractional": item["updated_at"] = "2027-01-15T08:00:00.000Z"
        default: break
        }

        let data = try JSONSerialization.data(withJSONObject: item)
        let network = StubGitHubNetwork { _ in .http(200, data: data) }

        let result = try await GitHubRepositoryDetails(
            client: GitHubClient(session: network.session, baseURL: network.baseURL)
        ).load(repositoryID: 123)

        #expect(result.gitHubURL == nil)
        #expect(
            result.updatedAt == (scenario == "fractional" ? DetailsFixtures.item.updatedAt : nil))
        #expect(result.name == "swift-example")
    }

    @Test(arguments: [404, 403, 500])
    func mapsHTTPFailures(status: Int) async {
        let network = StubGitHubNetwork { _ in .http(status, data: Data()) }
        let repository = GitHubRepositoryDetails(
            client: GitHubClient(session: network.session, baseURL: network.baseURL))

        await #expect(throws: RepositoryFailure.http(status: status)) {
            try await repository.load(repositoryID: 123)
        }
    }

    @Test(arguments: [Int64(0), -1])
    func invalidIDsNeverReachTheNetwork(id: Int64) async {
        let network = StubGitHubNetwork { _ in .error(.badURL) }
        let repository = GitHubRepositoryDetails(
            client: GitHubClient(session: network.session, baseURL: network.baseURL))

        await #expect(throws: RepositoryFailure.http(status: 404)) {
            try await repository.load(repositoryID: id)
        }

        #expect(network.state.requests.isEmpty)
    }

    @Test
    func cancellationStopsTheUnderlyingRequest() async {
        let network = StubGitHubNetwork { _ in .suspended }
        let repository = GitHubRepositoryDetails(
            client: GitHubClient(session: network.session, baseURL: network.baseURL))

        let task = Task { try await repository.load(repositoryID: 123) }
        await network.state.waitUntilStarted()
        task.cancel()

        await #expect(throws: CancellationError.self) { try await task.value }
        await network.state.waitUntilStopped()
    }

    @Test(arguments: [false, true])
    func primaryLimitsStayWithinTheirBucketAndSecondaryLimitsApplyAcrossFeatures(secondary: Bool)
        async throws
    {
        let data = try JSONSerialization.data(withJSONObject: GitHubJSON.repository)
        let network = StubGitHubNetwork { request in
            if request.url?.path == "/search/repositories" {
                return .http(
                    403,
                    headers: secondary
                        ? ["Retry-After": "60"]
                        : [
                            "X-RateLimit-Remaining": "0", "X-RateLimit-Resource": "search",
                            "X-RateLimit-Reset": "1800000060",
                        ], data: Data())
            }

            return .http(200, data: data)
        }

        let client = GitHubClient(
            session: network.session, baseURL: network.baseURL,
            now: { Date(timeIntervalSince1970: 1_800_000_000) })
        let search = GitHubSearchRepository(client: client)
        let details = GitHubRepositoryDetails(client: client)
        let failure = RepositoryFailure.rateLimited(
            retryAt: Date(timeIntervalSince1970: 1_800_000_060))

        await #expect(throws: failure) { try await search.search(query: "swift") }
        if secondary {
            await #expect(throws: failure) { try await details.load(repositoryID: 123) }
            #expect(network.state.requests.count == 1)
        } else {
            #expect(try await details.load(repositoryID: 123).id == 123)
            #expect(network.state.requests.count == 2)
        }
    }
}
