import Foundation
import SwiftData

actor SwiftDataFavoritesRepository: FavoritesRepository {
    private let makeContainer: @Sendable () throws -> ModelContainer
    private let now: @Sendable () -> Date
    private var store: FavoritesStore?

    init(
        makeContainer: @escaping @Sendable () throws -> ModelContainer = {
            try SwiftDataFavoritesRepository.makeDefaultContainer()
        }, now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.makeContainer = makeContainer
        self.now = now
    }

    func observeFavorites() async -> AsyncThrowingStream<[RepositorySummary], any Error> {
        do {
            return try await openStore().observe()
        } catch {
            return AsyncThrowingStream { $0.finish(throwing: FavoritesFailure.read) }
        }
    }

    func save(_ repository: RepositorySummary) async throws {
        do {
            try Task.checkCancellation()
            try await openStore().save(repository, at: now())
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw FavoritesFailure.write
        }
    }

    func remove(repositoryID: Int64) async throws {
        do {
            try Task.checkCancellation()
            try await openStore().remove(repositoryID: repositoryID)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw FavoritesFailure.write
        }
    }

    func savedSnapshot(repositoryID: Int64) async throws -> RepositorySummary? {
        do {
            try Task.checkCancellation()
            return try await openStore().snapshot(repositoryID: repositoryID)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw FavoritesFailure.read
        }
    }

    private func openStore() throws -> FavoritesStore {
        if let store { return store }

        // Opening storage and creating its executor happen on this actor, away from the UI.
        let newStore = FavoritesStore(modelContainer: try makeContainer())
        store = newStore

        return newStore
    }

    static func makeDefaultContainer() throws -> ModelContainer {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true)
        let configuration = ModelConfiguration(
            url: directory.appendingPathComponent("Favorites.store"), cloudKitDatabase: .none)

        return try ModelContainer(for: FavoriteRecord.self, configurations: configuration)
    }
}

@ModelActor
private actor FavoritesStore {
    private var observers:
        [UUID: AsyncThrowingStream<[RepositorySummary], any Error>.Continuation] = [:]

    func observe() throws -> AsyncThrowingStream<[RepositorySummary], any Error> {
        let context = makeContext()
        let items = try records(in: context).map { try $0.snapshot() }
        let id = UUID()
        let (stream, continuation) = AsyncThrowingStream<[RepositorySummary], any Error>
            .makeStream(bufferingPolicy: .bufferingNewest(1))

        observers[id] = continuation
        continuation.yield(items)
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeObserver(id) }
        }

        return stream
    }

    func save(_ repository: RepositorySummary, at date: Date) throws {
        try Task.checkCancellation()
        let context = makeContext()

        do {
            let existing = try records(in: context)

            guard !existing.contains(where: { $0.id == repository.id }) else {
                publish(try existing.map { try $0.snapshot() })
                return
            }

            let record = FavoriteRecord(repository: repository, savedAt: date)
            _ = try record.snapshot()
            let items = try (existing + [record]).sorted {
                $0.savedAt == $1.savedAt ? $0.id > $1.id : $0.savedAt > $1.savedAt
            }.map { try $0.snapshot() }

            context.insert(record)
            try context.save()

            // Publication cannot fail after a successful commit: values were prepared above.
            publish(items)
        } catch {
            context.rollback()
            throw error
        }
    }

    func remove(repositoryID: Int64) throws {
        try Task.checkCancellation()
        let context = makeContext()

        do {
            let existing = try records(in: context)
            let items = try existing.filter { $0.id != repositoryID }.map { try $0.snapshot() }

            for record in existing where record.id == repositoryID {
                context.delete(record)
            }

            try context.save()
            publish(items)
        } catch {
            context.rollback()
            throw error
        }
    }

    func snapshot(repositoryID: Int64) throws -> RepositorySummary? {
        try Task.checkCancellation()

        let context = makeContext()

        return try records(in: context).first(where: { $0.id == repositoryID })?.snapshot()
    }

    private func makeContext() -> ModelContext {
        // A failed deletion can remain cached after rollback on iOS 18. Each operation
        // gets a clean unit of work; the container and actor still serialize the same store.
        let context = ModelContext(modelContainer)
        context.autosaveEnabled = false

        return context
    }

    private func records(in context: ModelContext) throws -> [FavoriteRecord] {
        try context.fetch(
            FetchDescriptor<FavoriteRecord>(sortBy: [
                SortDescriptor(\FavoriteRecord.savedAt, order: .reverse),
                SortDescriptor(\FavoriteRecord.id, order: .reverse),
            ]))
    }

    private func publish(_ items: [RepositorySummary]) {
        for observer in observers.values { observer.yield(items) }
    }

    private func removeObserver(_ id: UUID) {
        observers[id] = nil
    }
}
