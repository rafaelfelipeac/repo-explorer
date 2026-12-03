protocol RepositorySearch: Sendable {
    func search(request: SearchRequest, page: Int) async throws -> SearchResult
}
