import Foundation

actor GitHubSearchRepository: RepositorySearch {
    private let client: GitHubClient

    init(client: GitHubClient) { self.client = client }

    init(
        session: URLSession, baseURL: URL = URL(string: "https://api.github.com")!,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        client = GitHubClient(session: session, baseURL: baseURL, now: now)
    }

    func search(query: String) async throws -> SearchResult {
        try Task.checkCancellation()
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return SearchResult(repositories: [], incomplete: false) }
        do {
            let data = try await client.get(
                path: "search/repositories",
                query: [
                    URLQueryItem(name: "q", value: keyword), URLQueryItem(name: "page", value: "1"),
                    URLQueryItem(name: "per_page", value: "30"),
                ], resource: .search)
            let result = try JSONDecoder().decode(GitHubSearchResponse.self, from: data)
                .toSearchResult()
            try Task.checkCancellation()
            return result
        } catch { throw try GitHubHTTPFailure.transport(error) }
    }
}
