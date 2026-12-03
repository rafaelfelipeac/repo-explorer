import Foundation
import Testing

@testable import RepoExplorer

@Suite("GitHub first-page search", .timeLimit(.minutes(1)))
struct GitHubSearchRepositoryTests {
    @Test
    func encodesTheKeywordAndSendsTheAgreedHeadersAndFirstPage() async throws {
        let body = try GitHubJSON.response()
        let network = StubGitHubNetwork { _ in .http(200, data: body) }
        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)
        let keyword = "C++ & Swift/こんにちは + #?"

        let result = try await repository.search(query: "  " + keyword + "\n")

        let request = try #require(network.state.requests.first)
        let url = try #require(request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(url.path == "/search/repositories")
        #expect(!url.absoluteString.contains("+"))
        #expect(url.absoluteString.contains("C%2B%2B"))
        #expect(request.httpMethod == "GET")
        #expect(
            components.queryItems == [
                URLQueryItem(name: "q", value: keyword), URLQueryItem(name: "page", value: "1"),
                URLQueryItem(name: "per_page", value: "30"),
            ])
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/vnd.github+json")
        #expect(request.value(forHTTPHeaderField: "X-GitHub-Api-Version") == "2026-03-10")
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "RepoExplorer-iOS")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(
            result
                == SearchResult(
                    repositories: [
                        RepositorySummary(
                            id: 123, name: "swift-example", owner: "example", description: nil,
                            language: nil, stars: 42, forks: 3,
                            gitHubURL: URL(string: "https://github.com/example/swift-example"),
                            updatedAt: nil)
                    ], incomplete: false))
    }

    @Test(arguments: [false, true])
    func retainsIncompleteInformationEvenWithNoItems(empty: Bool) async throws {
        let body = try GitHubJSON.response(
            items: empty ? [] : [GitHubJSON.repository], incomplete: true)
        let network = StubGitHubNetwork { _ in .http(200, data: body) }

        let result = try await GitHubSearchRepository(
            session: network.session, baseURL: network.baseURL
        ).search(query: "swift")

        #expect(result.incomplete)
        #expect(result.repositories.isEmpty == empty)
    }

    @Test
    func toleratesAbsentOptionalFieldsAndDeduplicatesIDsInResponseOrder() async throws {
        var item = GitHubJSON.repository

        item.removeValue(forKey: "description")
        item["language"] = "   "
        item["html_url"] = "not a usable link"
        let body = try GitHubJSON.response(items: [item, item])
        let network = StubGitHubNetwork { _ in .http(200, data: body) }

        let result = try await GitHubSearchRepository(
            session: network.session, baseURL: network.baseURL
        ).search(query: "swift")

        #expect(result.repositories.count == 1)
        #expect(result.repositories.first?.description == nil)
        #expect(result.repositories.first?.language == nil)
    }

    @Test(arguments: [
        "id", "name", "full_name", "owner", "stargazers_count", "forks_count", "html_url",
    ])
    func rejectsMissingRequiredMetadata(field: String) async throws {
        var item = GitHubJSON.repository

        item.removeValue(forKey: field)
        let body = try GitHubJSON.response(items: [item])
        try await expectInvalid(body)
    }

    @Test(arguments: [
        "id", "name", "owner", "full_name", "stars", "forks", "type", "total", "json", "envelope",
    ])
    func rejectsMalformedOrInvalidData(scenario: String) async throws {
        var item = GitHubJSON.repository
        switch scenario {
        case "id": item["id"] = 0
        case "name": item["name"] = " "
        case "owner": item["owner"] = ["login": " "]
        case "full_name": item["full_name"] = "different/repository"
        case "stars": item["stargazers_count"] = -1
        case "forks": item["forks_count"] = -1
        case "type": item["id"] = "123"
        default: break
        }

        let body: Data
        if scenario == "json" {
            body = Data("invalid json".utf8)
        } else if scenario == "envelope" {
            body = Data("{\"items\":[]}".utf8)
        } else {
            body = try GitHubJSON.response(items: [item], total: scenario == "total" ? -1 : 1)
        }

        try await expectInvalid(body)
    }

    @Test(arguments: [403, 422, 500, 503])
    func mapsHTTPFailuresWithoutExposingServerMessages(status: Int) async throws {
        let network = StubGitHubNetwork { _ in
            .http(status, data: Data("{\"message\":\"private server detail\"}".utf8))
        }

        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)

        await #expect(throws: RepositoryFailure.http(status: status)) {
            try await repository.search(query: "swift")
        }
    }

    @Test(arguments: [
        URLError.notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .timedOut,
    ])
    func mapsTransportFailures(code: URLError.Code) async {
        let network = StubGitHubNetwork { _ in .error(code) }
        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)
        let expected: RepositoryFailure = code == .timedOut ? .timeout : .connectivity

        await #expect(throws: expected) { try await repository.search(query: "swift") }
    }

    @Test
    func cancellationStopsTheUnderlyingURLSessionRequest() async {
        let network = StubGitHubNetwork { _ in .suspended }
        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)

        let task = Task { try await repository.search(query: "swift") }
        await network.state.waitUntilStarted()
        task.cancel()

        await #expect(throws: CancellationError.self) { try await task.value }
        await network.state.waitUntilStopped()
    }

    @Test
    func transportCancellationStaysCancellation() async {
        let network = StubGitHubNetwork { _ in .error(.cancelled) }
        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)

        await #expect(throws: CancellationError.self) {
            try await repository.search(query: "swift")
        }
    }

    @Test
    func blankInputMakesNoNetworkRequest() async throws {
        let network = StubGitHubNetwork { _ in .error(.badURL) }

        let result = try await GitHubSearchRepository(
            session: network.session, baseURL: network.baseURL
        ).search(query: " \n")

        #expect(result == SearchResult(repositories: [], incomplete: false))
        #expect(network.state.requests.isEmpty)
    }

    private func expectInvalid(_ body: Data) async throws {
        let network = StubGitHubNetwork { _ in .http(200, data: body) }
        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)

        await #expect(throws: RepositoryFailure.invalidResponse) {
            try await repository.search(query: "swift")
        }
    }
}
