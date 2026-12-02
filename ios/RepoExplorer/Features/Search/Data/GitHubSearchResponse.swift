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
        guard totalCount >= 0 else { throw SearchFailure.invalidResponse }
        var ids: Set<Int64> = []
        let repositories = try items.map { try $0.toSummary() }.filter {
            ids.insert($0.id).inserted
        }
        return SearchResult(repositories: repositories, incomplete: incomplete)
    }
}

struct GitHubRepositoryResponse: Decodable {
    let id: Int64
    let name: String
    let fullName: String
    let owner: Owner
    let description: String?
    let language: String?
    let stars: Int
    let forks: Int
    let htmlURL: String

    struct Owner: Decodable {
        let login: String
    }

    enum CodingKeys: String, CodingKey {
        case id, name, owner, description, language
        case fullName = "full_name"
        case stars = "stargazers_count"
        case forks = "forks_count"
        case htmlURL = "html_url"
    }

    func toSummary() throws -> RepositorySummary {
        guard id > 0, name.nonblank != nil, owner.login.nonblank != nil,
            stars >= 0, forks >= 0,
            fullName.caseInsensitiveCompare("\(owner.login)/\(name)") == .orderedSame
        else { throw SearchFailure.invalidResponse }
        // Links and the remaining Details metadata are introduced with Details.
        return RepositorySummary(
            id: id, name: name, owner: owner.login, description: description?.nonblank,
            language: language?.nonblank, stars: stars
        )
    }
}

extension String {
    fileprivate var nonblank: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}
