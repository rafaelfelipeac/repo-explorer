struct SearchResult: Equatable, Sendable {
    let repositories: [RepositorySummary]
    let incomplete: Bool
    let nextPage: Int?
    let limitReached: Bool

    init(
        repositories: [RepositorySummary], incomplete: Bool, nextPage: Int? = nil,
        limitReached: Bool = false
    ) {
        self.repositories = repositories
        self.incomplete = incomplete
        self.nextPage = nextPage
        self.limitReached = limitReached
    }
}
