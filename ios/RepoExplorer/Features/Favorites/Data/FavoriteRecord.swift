import Foundation
import SwiftData

@Model
final class FavoriteRecord {
    @Attribute(.unique) var id: Int64
    var name: String
    var owner: String
    var repositoryDescription: String?
    var language: String?
    var stars: Int
    var forks: Int
    var gitHubURL: String?
    var updatedAt: Date?
    var savedAt: Date

    init(repository: RepositorySummary, savedAt: Date) {
        id = repository.id
        name = repository.name
        owner = repository.owner
        repositoryDescription = repository.description
        language = repository.language
        stars = repository.stars
        forks = repository.forks
        gitHubURL = repository.gitHubURL?.absoluteString
        updatedAt = repository.updatedAt
        self.savedAt = savedAt
    }

    func snapshot() throws -> RepositorySummary {
        guard id > 0, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            !owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            stars >= 0, forks >= 0
        else { throw FavoritesFailure.read }

        return RepositorySummary(
            id: id, name: name, owner: owner, description: repositoryDescription,
            language: language, stars: stars, forks: forks,
            gitHubURL: gitHubURL.flatMap {
                GitHubRepositoryURL.validated($0, owner: owner, name: name)
            }, updatedAt: updatedAt)
    }
}
