@testable import RepoExplorer

// Existing first-page tests use default options; pagination tests call the full contract.
extension RepositorySearch {
    func search(query: String) async throws -> SearchResult {
        try await search(request: SearchRequest(keyword: query), page: 1)
    }
}
