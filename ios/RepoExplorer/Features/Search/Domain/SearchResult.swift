struct SearchResult: Equatable, Sendable {
    let repositories: [RepositorySummary]
    let incomplete: Bool
}
