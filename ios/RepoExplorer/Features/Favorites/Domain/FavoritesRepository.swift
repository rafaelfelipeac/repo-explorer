import Foundation

protocol FavoritesRepository: Sendable {
    func observeFavorites() async -> AsyncThrowingStream<[RepositorySummary], any Error>
    func save(_ repository: RepositorySummary) async throws
    func remove(repositoryID: Int64) async throws
    func savedSnapshot(repositoryID: Int64) async throws -> RepositorySummary?
}

enum FavoritesFailure: Error, Equatable {
    case read, write
}
