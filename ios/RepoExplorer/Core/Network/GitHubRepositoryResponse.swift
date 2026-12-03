import Foundation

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
    let updatedAt: String?

    struct Owner: Decodable {
        let login: String
    }

    enum CodingKeys: String, CodingKey {
        case id, name, owner, description, language
        case fullName = "full_name"
        case stars = "stargazers_count"
        case forks = "forks_count"
        case htmlURL = "html_url"
        case updatedAt = "updated_at"
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)

        id = try values.decode(Int64.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
        fullName = try values.decode(String.self, forKey: .fullName)
        owner = try values.decode(Owner.self, forKey: .owner)
        description = try values.decodeIfPresent(String.self, forKey: .description)
        language = try values.decodeIfPresent(String.self, forKey: .language)
        stars = try values.decode(Int.self, forKey: .stars)
        forks = try values.decode(Int.self, forKey: .forks)
        htmlURL = try values.decode(String.self, forKey: .htmlURL)

        // A malformed optional timestamp does not invalidate otherwise usable metadata.
        updatedAt = try? values.decode(String.self, forKey: .updatedAt)
    }

    func toSummary() throws -> RepositorySummary {
        guard id > 0, name.nonblank != nil, owner.login.nonblank != nil,
            stars >= 0, forks >= 0,
            fullName.caseInsensitiveCompare("\(owner.login)/\(name)") == .orderedSame
        else { throw RepositoryFailure.invalidResponse }

        return RepositorySummary(
            id: id, name: name, owner: owner.login, description: description?.nonblank,
            language: language?.nonblank, stars: stars, forks: forks,
            gitHubURL: GitHubRepositoryURL.validated(htmlURL, owner: owner.login, name: name),
            updatedAt: updatedAt.flatMap { value in
                let formatter = ISO8601DateFormatter()
                formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

                return formatter.date(from: value) ?? ISO8601DateFormatter().date(from: value)
            }
        )
    }
}

extension String {
    fileprivate var nonblank: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}
