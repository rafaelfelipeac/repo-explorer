import Foundation

actor GitHubSearchRepository: RepositorySearch {
    private let session: URLSession
    private let baseURL: URL
    private let now: @Sendable () -> Date
    private var retryAt: Date?

    init(
        session: URLSession,
        baseURL: URL = URL(string: "https://api.github.com")!,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.session = session
        self.baseURL = baseURL
        self.now = now
    }

    func search(query: String) async throws -> SearchResult {
        try Task.checkCancellation()
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return SearchResult(repositories: [], incomplete: false) }
        if let retryAt, retryAt > now() { throw SearchFailure.rateLimited(retryAt: retryAt) }

        var components = URLComponents(
            url: baseURL.appendingPathComponent("search/repositories"),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            URLQueryItem(name: "q", value: keyword),
            URLQueryItem(name: "page", value: "1"),
            URLQueryItem(name: "per_page", value: "30"),
        ]
        // A literal plus must survive servers that interpret query '+' as a space.
        let encodedQuery = components?.percentEncodedQuery?.replacingOccurrences(
            of: "+", with: "%2B"
        )
        components?.percentEncodedQuery = encodedQuery
        guard let url = components?.url else { throw SearchFailure.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2026-03-10", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("RepoExplorer-iOS", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)
            try Task.checkCancellation()
            guard let response = response as? HTTPURLResponse else {
                throw SearchFailure.invalidResponse
            }
            guard response.statusCode == 200 else {
                let failure = GitHubSearchHTTPFailure.map(response, data: data, now: now())
                if case .rateLimited(let deadline) = failure {
                    // A later response must not shorten an already observed cooldown.
                    let effectiveDeadline = max(retryAt ?? deadline, deadline)
                    retryAt = effectiveDeadline
                    throw SearchFailure.rateLimited(retryAt: effectiveDeadline)
                }
                throw failure
            }
            let result = try JSONDecoder().decode(GitHubSearchResponse.self, from: data)
                .toSearchResult()
            try Task.checkCancellation()
            return result
        } catch {
            if Task.isCancelled || (error as? URLError)?.code == .cancelled
                || error is CancellationError
            {
                throw CancellationError()
            }
            if let failure = error as? SearchFailure { throw failure }
            if error is DecodingError { throw SearchFailure.invalidResponse }
            if let error = error as? URLError {
                switch error.code {
                case .timedOut: throw SearchFailure.timeout
                case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost,
                    .cannotConnectToHost, .dnsLookupFailed, .internationalRoamingOff,
                    .dataNotAllowed, .callIsActive:
                    throw SearchFailure.connectivity
                default: throw SearchFailure.unexpected
                }
            }
            throw SearchFailure.unexpected
        }
    }
}
