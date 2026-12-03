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

    func search(request: SearchRequest, page: Int) async throws -> SearchResult {
        try Task.checkCancellation()

        guard (1...GitHubPagination.lastPage).contains(page) else {
            throw RepositoryFailure.invalidResponse
        }

        guard !request.keyword.isEmpty else {
            return SearchResult(repositories: [], incomplete: false)
        }

        var keyword = request.keyword
        if let language = request.options.language { keyword += " language:\"\(language.name)\"" }

        var query = [
            URLQueryItem(name: "q", value: keyword),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "per_page", value: String(GitHubPagination.pageSize)),
        ]

        switch request.options.sort {
        case .bestMatch: break
        case .stars: query.append(URLQueryItem(name: "sort", value: "stars"))
        case .updated: query.append(URLQueryItem(name: "sort", value: "updated"))
        }

        if request.options.sort != .bestMatch {
            query.append(URLQueryItem(name: "order", value: "desc"))
        }

        do {
            let response = try await client.get(
                path: "search/repositories", query: query, resource: .search)

            let result = try JSONDecoder().decode(GitHubSearchResponse.self, from: response.data)
                .toSearchResult(
                    page: page, hasNextLink: GitHubPagination.hasNextLink(response.link))

            try Task.checkCancellation()

            return result
        } catch { throw try GitHubHTTPFailure.transport(error) }
    }
}
