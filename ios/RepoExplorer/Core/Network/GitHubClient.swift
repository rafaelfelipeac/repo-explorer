import Foundation

struct GitHubResponse: Sendable {
    let data: Data
    let link: String?
}

actor GitHubClient {
    enum Resource: String, Sendable { case search, core }

    private let session: URLSession
    private let baseURL: URL
    private let now: @Sendable () -> Date
    private var retryAt: [Resource: Date] = [:]
    private var secondaryRetryAt: Date?

    init(
        session: URLSession, baseURL: URL = URL(string: "https://api.github.com")!,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.session = session
        self.baseURL = baseURL
        self.now = now
    }

    func get(path: String, query: [URLQueryItem] = [], resource: Resource) async throws
        -> GitHubResponse
    {
        try Task.checkCancellation()

        if let deadline = [retryAt[resource], secondaryRetryAt].compactMap({ $0 }).max(),
            deadline > now()
        {
            throw RepositoryFailure.rateLimited(retryAt: deadline)
        }

        var components = URLComponents(
            url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        if !query.isEmpty { components?.queryItems = query }

        // Preserve literal '+' with servers that interpret it as a form-encoded space.
        let encoded = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        components?.percentEncodedQuery = encoded

        guard let url = components?.url else { throw RepositoryFailure.invalidResponse }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2026-03-10", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("RepoExplorer-iOS", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)

            try Task.checkCancellation()

            guard let response = response as? HTTPURLResponse else {
                throw RepositoryFailure.invalidResponse
            }

            guard response.statusCode == 200 else {
                let failure = GitHubHTTPFailure.map(response, data: data, now: now())

                if case .rateLimited(let deadline) = failure {
                    if response.value(forHTTPHeaderField: "X-RateLimit-Remaining") == "0" {
                        let bucket =
                            response.value(forHTTPHeaderField: "X-RateLimit-Resource")
                            .flatMap(Resource.init(rawValue:)) ?? resource
                        retryAt[bucket] = max(retryAt[bucket] ?? deadline, deadline)
                    }

                    if response.value(forHTTPHeaderField: "X-RateLimit-Remaining") != "0"
                        || response.value(forHTTPHeaderField: "Retry-After") != nil
                    {
                        secondaryRetryAt = max(secondaryRetryAt ?? deadline, deadline)
                    }

                    let effective = [retryAt[resource], secondaryRetryAt, deadline].compactMap {
                        $0
                    }.max()!

                    throw RepositoryFailure.rateLimited(retryAt: effective)
                }

                throw failure
            }

            return GitHubResponse(data: data, link: response.value(forHTTPHeaderField: "Link"))
        } catch { throw try GitHubHTTPFailure.transport(error) }
    }
}
