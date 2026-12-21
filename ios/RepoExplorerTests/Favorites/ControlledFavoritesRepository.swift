import Foundation

@testable import RepoExplorer

actor ControlledFavoritesRepository: FavoritesRepository {
    private var observers: [AsyncThrowingStream<[RepositorySummary], any Error>.Continuation] = []
    private var pending: [CheckedContinuation<Void, any Error>] = []
    private var waiters: [(Int, CheckedContinuation<Void, Never>)] = []
    private(set) var observationCount = 0
    private(set) var requests: [(Int64, Bool)] = []
    var snapshot: RepositorySummary?
    var snapshotFailure = false
    private var suspendedSnapshots: [CheckedContinuation<RepositorySummary?, any Error>] = []
    private var snapshotWaiters: [CheckedContinuation<Void, Never>] = []
    private let holdSnapshots: Bool
    private(set) var snapshotIDs: [Int64] = []

    init(
        snapshot: RepositorySummary? = nil, snapshotFailure: Bool = false,
        holdSnapshots: Bool = false
    ) {
        self.snapshot = snapshot
        self.snapshotFailure = snapshotFailure
        self.holdSnapshots = holdSnapshots
    }

    func observeFavorites() -> AsyncThrowingStream<[RepositorySummary], any Error> {
        observationCount += 1
        let (stream, continuation) = AsyncThrowingStream<[RepositorySummary], any Error>
            .makeStream()
        observers.append(continuation)
        continuation.yield(snapshot.map { [$0] } ?? [])

        return stream
    }

    func save(_ repository: RepositorySummary) async throws {
        try await write(id: repository.id, saved: true)
    }

    func remove(repositoryID: Int64) async throws {
        try await write(id: repositoryID, saved: false)
    }

    func savedSnapshot(repositoryID: Int64) async throws -> RepositorySummary? {
        snapshotIDs.append(repositoryID)

        if holdSnapshots {
            return try await withCheckedThrowingContinuation { continuation in
                suspendedSnapshots.append(continuation)
                let ready = snapshotWaiters
                snapshotWaiters.removeAll()
                for waiter in ready { waiter.resume() }
            }
        }

        if snapshotFailure { throw FavoritesFailure.read }

        return snapshot?.id == repositoryID ? snapshot : nil
    }

    func waitForSnapshot() async {
        guard snapshotIDs.isEmpty else { return }

        await withCheckedContinuation { snapshotWaiters.append($0) }
    }

    func finishSnapshot() {
        suspendedSnapshots.removeFirst().resume(returning: snapshot)
    }

    func publish(_ items: [RepositorySummary]) {
        for observer in observers { observer.yield(items) }
    }

    func failObservation() {
        for observer in observers { observer.finish(throwing: FavoritesFailure.read) }
        observers.removeAll()
    }

    func finishWrite(_ index: Int, fails: Bool = false) {
        if fails {
            pending[index].resume(throwing: FavoritesFailure.write)
        } else {
            pending[index].resume()
        }
    }

    func waitForWrites(_ count: Int) async {
        guard requests.count < count else { return }

        await withCheckedContinuation { waiters.append((count, $0)) }
    }

    private func write(id: Int64, saved: Bool) async throws {
        requests.append((id, saved))

        try await withCheckedThrowingContinuation { continuation in
            pending.append(continuation)
            let ready = waiters.filter { $0.0 <= requests.count }
            waiters.removeAll { $0.0 <= requests.count }

            for (_, waiter) in ready { waiter.resume() }
        }
    }
}
