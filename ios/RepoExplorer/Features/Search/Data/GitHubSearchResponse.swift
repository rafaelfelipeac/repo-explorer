import Foundation

// Wire-format types stay in Data; neither the ViewModel nor the views decode JSON.
struct GitHubSearchResponse: Decodable {
    let totalCount: Int64
    let incomplete: Bool
    let items: [GitHubRepositoryResponse]

    enum CodingKeys: String, CodingKey {
        case totalCount = "total_count"
        case incomplete = "incomplete_results"
        case items
    }

    func toSearchResult() throws -> SearchResult {
        guard totalCount >= 0 else { throw RepositoryFailure.invalidResponse }
        var ids: Set<Int64> = []
        let repositories = try items.map { try $0.toSummary() }.filter {
            ids.insert($0.id).inserted
        }
        return SearchResult(repositories: repositories, incomplete: incomplete)
    }
}
