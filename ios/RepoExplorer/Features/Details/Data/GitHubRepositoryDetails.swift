import Foundation

actor GitHubRepositoryDetails: RepositoryDetailsLoading {
    private let client: GitHubClient

    init(client: GitHubClient) { self.client = client }

    func load(repositoryID: Int64) async throws -> RepositorySummary {
        try Task.checkCancellation()

        guard repositoryID > 0 else { throw RepositoryFailure.http(status: 404) }

        do {
            // GitHub's ID lookup is isolated here because it is absent from its public REST reference.
            let httpResponse = try await client.get(
                path: "repositories/\(repositoryID)", resource: .core)

            let response = try JSONDecoder().decode(
                GitHubRepositoryResponse.self, from: httpResponse.data)

            guard response.id == repositoryID else { throw RepositoryFailure.invalidResponse }

            let result = try response.toSummary()

            try Task.checkCancellation()

            return result
        } catch { throw try GitHubHTTPFailure.transport(error) }
    }
}
