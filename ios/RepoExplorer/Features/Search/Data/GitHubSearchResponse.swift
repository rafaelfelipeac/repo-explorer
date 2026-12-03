import Foundation

struct GitHubSearchResponse: Decodable {
    let totalCount: Int64
    let incomplete: Bool
    let items: [GitHubRepositoryResponse]

    enum CodingKeys: String, CodingKey {
        case totalCount = "total_count"
        case incomplete = "incomplete_results"
        case items
    }

    func toSearchResult(page: Int, hasNextLink: Bool) throws -> SearchResult {
        guard totalCount >= 0, (1...GitHubPagination.lastPage).contains(page) else {
            throw RepositoryFailure.invalidResponse
        }

        let offset = (page - 1) * GitHubPagination.pageSize
        let count = min(GitHubPagination.pageSize, GitHubPagination.resultLimit - offset)

        let summaries = try items.map { try $0.toSummary() }
        let pageItems = summaries.prefix(count)

        var ids: Set<Int64> = []
        let repositories = pageItems.filter { ids.insert($0.id).inserted }

        let atLimit = offset + pageItems.count >= GitHubPagination.resultLimit
        let nextPage =
            !atLimit && items.count >= GitHubPagination.pageSize && hasNextLink ? page + 1 : nil

        return SearchResult(
            repositories: repositories, incomplete: incomplete, nextPage: nextPage,
            limitReached: atLimit && totalCount > Int64(GitHubPagination.resultLimit))
    }
}
