import Foundation
import SwiftData

enum FavoritesComposition {
    static func makeRepository() -> any FavoritesRepository {
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments

            if arguments.contains(where: { $0.hasPrefix("--ui-test-") }) {
                let prefix = "--ui-test-favorites-store="
                let storeID = arguments.first(where: { $0.hasPrefix(prefix) })
                    .flatMap { UUID(uuidString: String($0.dropFirst(prefix.count))) }
                let reset = arguments.contains("--ui-test-favorites-reset")
                let repository = SwiftDataFavoritesRepository(makeContainer: {
                    if let storeID {
                        let base = try FileManager.default.url(
                            for: .applicationSupportDirectory, in: .userDomainMask,
                            appropriateFor: nil, create: true)
                        let directory = base.appendingPathComponent("UITestFavorites")
                            .appendingPathComponent(storeID.uuidString)

                        if reset && FileManager.default.fileExists(atPath: directory.path) {
                            try FileManager.default.removeItem(at: directory)
                        }

                        try FileManager.default.createDirectory(
                            at: directory, withIntermediateDirectories: true)
                        let configuration = ModelConfiguration(
                            url: directory.appendingPathComponent("Favorites.store"),
                            cloudKitDatabase: .none)

                        return try ModelContainer(
                            for: FavoriteRecord.self, configurations: configuration)
                    }

                    return try makeMemoryContainer()
                })

                return ScenarioFavoritesRepository(repository: repository, arguments: arguments)
            }
        #endif

        return SwiftDataFavoritesRepository()
    }

    static func makeMemoryContainer() throws -> ModelContainer {
        try ModelContainer(
            for: FavoriteRecord.self,
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }
}

#if DEBUG
    private actor ScenarioFavoritesRepository: FavoritesRepository {
        let repository: any FavoritesRepository
        let arguments: [String]
        private var readAttempts = 0
        private var writeAttempts: [String: Int] = [:]

        init(repository: any FavoritesRepository, arguments: [String]) {
            self.repository = repository
            self.arguments = arguments
        }

        func observeFavorites() async -> AsyncThrowingStream<[RepositorySummary], any Error> {
            readAttempts += 1

            if readAttempts == 1 && arguments.contains("--ui-test-favorites=readFailure") {
                return AsyncThrowingStream { $0.finish(throwing: FavoritesFailure.read) }
            }

            return await repository.observeFavorites()
        }

        func save(_ snapshot: RepositorySummary) async throws {
            try await prepareWrite("save.\(snapshot.id)")
            try await repository.save(snapshot)
        }

        func remove(repositoryID: Int64) async throws {
            try await prepareWrite("remove.\(repositoryID)")
            try await repository.remove(repositoryID: repositoryID)
        }

        func savedSnapshot(repositoryID: Int64) async throws -> RepositorySummary? {
            try await repository.savedSnapshot(repositoryID: repositoryID)
        }

        private func prepareWrite(_ key: String) async throws {
            writeAttempts[key, default: 0] += 1

            if writeAttempts[key] == 1 && arguments.contains("--ui-test-favorites=writeFailure") {
                throw FavoritesFailure.write
            }

            if arguments.contains("--ui-test-favorites=slowWrite") {
                try await Task.sleep(for: .seconds(8))
            }
        }
    }
#endif
