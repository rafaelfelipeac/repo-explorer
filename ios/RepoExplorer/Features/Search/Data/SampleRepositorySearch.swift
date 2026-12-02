import Foundation

struct SampleRepositorySearch: RepositorySearch {
    private let delay: Duration

    init(delay: Duration = .milliseconds(300)) {
        self.delay = delay
    }

    func search(query: String) async throws -> SearchResult {
        // A short sample-only delay makes the loading state observable in the running app.
        try await Task.sleep(for: delay)
        try Task.checkCancellation()
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return SearchResult(repositories: [], incomplete: false) }

        let matches = Self.repositories.filter { repository in
            let searchable = [
                repository.name, repository.owner, repository.description ?? "",
                repository.language ?? "",
            ].joined(separator: " ")
            return searchable.range(of: keyword, options: .caseInsensitive) != nil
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
