import Foundation

struct SampleRepositorySearch: RepositorySearch {
    private let delay: Duration

    init(delay: Duration = .milliseconds(300)) {
        self.delay = delay
    }

    func search(request: SearchRequest, page: Int) async throws -> SearchResult {
        // A short sample-only delay makes the loading state observable in the running app.
        try await Task.sleep(for: delay)
        try Task.checkCancellation()

        let keyword = request.keyword

        guard page == 1, !keyword.isEmpty else {
            return SearchResult(repositories: [], incomplete: false)
        }

        var matches = Self.repositories.filter { repository in
            let searchable = [
                repository.name, repository.owner, repository.description ?? "",
                repository.language ?? "",
            ].joined(separator: " ")

            return searchable.range(of: keyword, options: .caseInsensitive) != nil
        }

        if let language = request.options.language {
            matches = matches.filter {
                $0.language?.caseInsensitiveCompare(language.name) == .orderedSame
            }
        }

        switch request.options.sort {
        case .bestMatch: break
        case .stars: matches.sort { $0.stars == $1.stars ? $0.id < $1.id : $0.stars > $1.stars }
        case .updated:
            matches.sort { ($0.updatedAt ?? .distantPast) > ($1.updatedAt ?? .distantPast) }
        }

        return SearchResult(repositories: matches, incomplete: false)
    }

    // Fictional local examples, not snapshots of live GitHub repositories.
    static let repositories: [RepositorySummary] = [
        RepositorySummary(
            id: 1, name: "swift-notes", owner: "sample-dev",
            description: "Practical Swift examples for Android developers.",
            language: "Swift", stars: 128, forks: 0, gitHubURL: nil, updatedAt: nil
        ),
        RepositorySummary(
            id: 2, name: "swiftui-catalog", owner: "sample-dev",
            description: "Small SwiftUI screens exploring state and layout.",
            language: "Swift", stars: 256, forks: 0, gitHubURL: nil, updatedAt: nil
        ),
        RepositorySummary(
            id: 3, name: "compose-patterns", owner: "sample-dev",
            description: "State and layout examples for Jetpack Compose.",
            language: "Kotlin", stars: 96, forks: 0, gitHubURL: nil, updatedAt: nil
        ),
        RepositorySummary(
            id: 4, name: "minimal-repository", owner: "example",
            description: nil, language: nil, stars: 0, forks: 0, gitHubURL: nil, updatedAt: nil
        ),
    ]
}
