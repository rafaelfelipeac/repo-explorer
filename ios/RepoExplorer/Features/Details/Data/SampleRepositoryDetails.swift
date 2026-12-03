import Foundation

struct SampleRepositoryDetails: RepositoryDetailsLoading {
    func load(repositoryID: Int64) async throws -> RepositorySummary {
        try Task.checkCancellation()

        guard let item = SampleRepositorySearch.repositories.first(where: { $0.id == repositoryID })
        else { throw RepositoryFailure.http(status: 404) }

        return RepositorySummary(
            id: item.id, name: item.name, owner: item.owner,
            description: item.description, language: item.language, stars: item.stars,
            forks: 7,
            gitHubURL: GitHubRepositoryURL.validated(
                "https://github.com/\(item.owner)/\(item.name)", owner: item.owner, name: item.name),
            updatedAt: Date(timeIntervalSince1970: 1_800_000_000))
    }
}
