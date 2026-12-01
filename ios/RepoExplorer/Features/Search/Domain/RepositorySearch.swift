protocol RepositorySearch: Sendable {
    func search(query: String) async throws -> [RepositorySummary]
}
