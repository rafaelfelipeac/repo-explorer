import Foundation
import SwiftData
import Testing

@testable import RepoExplorer

@Suite("SwiftData favorite snapshots", .timeLimit(.minutes(1)))
struct SwiftDataFavoritesTests {
    @Test
    func publishesCommittedChangesAndPreservesOriginalSnapshots() async throws {
        let repository = memoryRepository()
        var iterator = await repository.observeFavorites().makeAsyncIterator()

        #expect(try await iterator.next() == [])

        try await repository.save(DetailsFixtures.item)

        #expect(try await iterator.next() == [DetailsFixtures.item])

        let changed = RepositorySummary(
            id: 123, name: "changed", owner: "someone", description: nil, language: nil,
            stars: 999, forks: 999, gitHubURL: nil, updatedAt: nil)
        try await repository.save(changed)

        #expect(try await iterator.next() == [DetailsFixtures.item])
        #expect(try await repository.savedSnapshot(repositoryID: 123) == DetailsFixtures.item)

        try await repository.remove(repositoryID: 123)

        #expect(try await iterator.next() == [])

        try await repository.remove(repositoryID: 123)

        #expect(try await iterator.next() == [])
        #expect(try await repository.savedSnapshot(repositoryID: 123) == nil)
    }

    @Test
    func ordersBySaveTimeThenIDAndResavingDoesNotMoveAnExistingItem() async throws {
        let clock = FavoritesTestClock()
        let repository = memoryRepository(now: { clock.date })
        try await repository.save(SearchTestRepositories.swift)
        try await repository.save(SearchTestRepositories.kotlin)

        var iterator = await repository.observeFavorites().makeAsyncIterator()
        let initial = try #require(try await iterator.next())

        #expect(initial.map(\.id) == [200, 100])

        clock.advance(10)
        try await repository.save(SearchTestRepositories.swift)

        #expect(try await iterator.next()?.map(\.id) == [200, 100])

        try await repository.remove(repositoryID: 100)
        _ = try await iterator.next()
        try await repository.save(SearchTestRepositories.swift)

        #expect(try await iterator.next()?.map(\.id) == [100, 200])
    }

    @Test
    func diskStoreSurvivesCreatingANewRepository() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Favorites.store")

        do {
            let first = diskRepository(url)
            try await first.save(DetailsFixtures.item)
        }

        let reopened = diskRepository(url)

        #expect(try await reopened.savedSnapshot(repositoryID: 123) == DetailsFixtures.item)

        try await reopened.remove(repositoryID: 123)
        let third = diskRepository(url)

        #expect(try await third.savedSnapshot(repositoryID: 123) == nil)
    }

    @Test
    func concurrentDuplicateSavesCreateOneSnapshot() async throws {
        let repository = memoryRepository()

        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<10 {
                group.addTask { try await repository.save(DetailsFixtures.item) }
            }
            try await group.waitForAll()
        }

        var iterator = await repository.observeFavorites().makeAsyncIterator()

        #expect(try await iterator.next() == [DetailsFixtures.item])
    }

    @Test
    func openingFailureCanBeRetriedWithoutReplacingTheStoreWithMemory() async throws {
        let gate = FavoritesContainerGate()
        let repository = SwiftDataFavoritesRepository(makeContainer: {
            try gate.container()
        })
        var failed = await repository.observeFavorites().makeAsyncIterator()

        await #expect(throws: FavoritesFailure.read) { try await failed.next() }

        gate.allowOpening()
        var recovered = await repository.observeFavorites().makeAsyncIterator()

        #expect(try await recovered.next() == [])

        try await repository.save(DetailsFixtures.item)

        #expect(try await recovered.next() == [DetailsFixtures.item])
    }

    @Test
    func failedDiskWritesRollBackInsertsAndRemovals() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Favorites.store")

        do {
            let writable = diskRepository(url)
            try await writable.save(DetailsFixtures.item)
        }

        let readOnly = diskRepository(url, allowsSave: false)

        await #expect(throws: FavoritesFailure.write) {
            try await readOnly.save(SearchTestRepositories.swift)
        }
        #expect(try await readOnly.savedSnapshot(repositoryID: 1) == nil)

        await #expect(throws: FavoritesFailure.write) {
            try await readOnly.remove(repositoryID: 123)
        }
        #expect(try await readOnly.savedSnapshot(repositoryID: 123) == DetailsFixtures.item)

        let reopened = diskRepository(url)

        #expect(try await reopened.savedSnapshot(repositoryID: 123) == DetailsFixtures.item)
        #expect(try await reopened.savedSnapshot(repositoryID: 1) == nil)
    }

    private func memoryRepository(now: @escaping @Sendable () -> Date = { Date() })
        -> SwiftDataFavoritesRepository
    {
        SwiftDataFavoritesRepository(
            makeContainer: { try FavoritesComposition.makeMemoryContainer() }, now: now)
    }

    private func diskRepository(_ url: URL, allowsSave: Bool = true) -> SwiftDataFavoritesRepository
    {
        SwiftDataFavoritesRepository(makeContainer: {
            try ModelContainer(
                for: FavoriteRecord.self,
                configurations: ModelConfiguration(
                    url: url, allowsSave: allowsSave, cloudKitDatabase: .none))
        })
    }
}

private final class FavoritesTestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current = Date(timeIntervalSince1970: 1_800_000_000)

    var date: Date { lock.withLock { current } }

    func advance(_ seconds: TimeInterval) {
        lock.withLock { current.addTimeInterval(seconds) }
    }
}

private final class FavoritesContainerGate: @unchecked Sendable {
    private let lock = NSLock()
    private var ready = false

    func allowOpening() { lock.withLock { ready = true } }

    func container() throws -> ModelContainer {
        guard lock.withLock({ ready }) else { throw FavoritesFailure.read }

        return try FavoritesComposition.makeMemoryContainer()
    }
}
