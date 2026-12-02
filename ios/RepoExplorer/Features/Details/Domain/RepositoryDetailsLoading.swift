protocol RepositoryDetailsLoading: Sendable {
    func load(repositoryID: Int64) async throws -> RepositorySummary
}
