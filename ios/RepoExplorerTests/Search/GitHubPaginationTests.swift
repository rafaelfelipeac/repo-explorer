import Foundation
import Testing

@testable import RepoExplorer

@Suite("GitHub search pages and options", .timeLimit(.minutes(1)))
struct GitHubPaginationTests {
    @Test(arguments: SearchSort.allCases)
    func sendsOptionsAndPageWithoutChangingTheKeyword(sort: SearchSort) async throws {
        let data = try GitHubJSON.response()
        let network = StubGitHubNetwork { _ in .http(200, data: data) }
        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)
        let options = SearchOptions(sort: sort, language: SearchLanguage("Common Lisp"))
        _ = try await repository.search(
            request: SearchRequest(keyword: " C++ & swift ", options: options), page: 2)

        let request = try #require(network.state.requests.first)
        let url = try #require(request.url)
        let items = try #require(
            URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)

        let values = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })

        #expect(values["q"] == "C++ & swift language:\"Common Lisp\"")
        #expect(values["page"] == "2")
        #expect(values["per_page"] == "30")
        #expect(values["sort"] == (sort == .bestMatch ? nil : sort == .stars ? "stars" : "updated"))
        #expect(values["order"] == (sort == .bestMatch ? nil : "desc"))
        #expect(url.absoluteString.contains("C%2B%2B"))
    }

    @Test(arguments: [
        "full", "short", "empty", "noLink", "duplicates", "lastFull", "cap", "exactCap",
    ])
    func paginationUsesRawPageSizeNextLinksAndTheSearchCap(scenario: String) async throws {
        let page = scenario == "lastFull" ? 33 : ["cap", "exactCap"].contains(scenario) ? 34 : 1
        let count = scenario == "empty" ? 0 : scenario == "short" ? 29 : 30
        let items = (0..<count).map { index -> [String: Any] in
            var item = GitHubJSON.repository

            item["id"] = scenario == "duplicates" ? 1 : index + 1
            return item
        }

        let data = try GitHubJSON.response(
            items: items, total: scenario == "exactCap" ? 1_000 : 2_000)
        let headers =
            scenario == "noLink"
            ? [:] : ["Link": "<https://api.github.com/search/repositories?page=2>; rel=\"next\""]
        let network = StubGitHubNetwork { _ in .http(200, headers: headers, data: data) }

        let result = try await GitHubSearchRepository(
            session: network.session, baseURL: network.baseURL
        )
        .search(request: SearchRequest(keyword: "swift"), page: page)
        let hasNext = ["full", "duplicates", "lastFull"].contains(scenario)

        #expect(result.nextPage == (hasNext ? page + 1 : nil))
        #expect(result.limitReached == (scenario == "cap"))
        #expect(
            result.repositories.count == (scenario == "duplicates" ? 1 : page == 34 ? 10 : count))
    }

    @Test(arguments: [0, -1, 35, Int.max])
    func invalidPagesDoNotReachHTTP(page: Int) async {
        let network = StubGitHubNetwork { _ in .error(.badURL) }
        let repository = GitHubSearchRepository(session: network.session, baseURL: network.baseURL)

        await #expect(throws: RepositoryFailure.invalidResponse) {
            try await repository.search(request: SearchRequest(keyword: "swift"), page: page)
        }

        #expect(network.state.requests.isEmpty)
    }

    @Test(arguments: [
        "<https://api.github.com/x?page=2>; rel=\"next\"",
        "<https://api.github.com/x?q=a,b>; title=\"has, comma; inside\"; rel=next",
        "<https://api.github.com/x>; type=\"application/json\"; REL = \"prev next\"",
        "<https://api.github.com/first>; rel=first, <https://api.github.com/next>; rel=next",
    ])
    func recognizesNextRelations(header: String) { #expect(GitHubPagination.hasNextLink(header)) }

    @Test(arguments: [
        "", "<>; rel=next", "<https://api.github.com/x>; rel=prev",
        "<https://api.github.com/x>; rel=\"nextness\"",
        "<https://api.github.com/x>; title=\"x; rel=next\"",
        "<https://api.github.com/x>; rel=\"next",
    ])
    func ignoresMissingOrUnrelatedRelations(header: String) {
        #expect(!GitHubPagination.hasNextLink(header))
    }
}
