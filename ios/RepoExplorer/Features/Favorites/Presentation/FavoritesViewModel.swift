import Observation

@MainActor
@Observable
final class FavoritesViewModel {
    private(set) var state = FavoritesUiState()

    @ObservationIgnored private let repository: any FavoritesRepository
    @ObservationIgnored private var observation: Task<Void, Never>?
    @ObservationIgnored private var writes: [Int64: Task<Void, Never>] = [:]
    @ObservationIgnored private var targets: [Int64: Bool] = [:]
    @ObservationIgnored private var finished: Set<Int64> = []
    @ObservationIgnored private var generation = 0

    init(repository: any FavoritesRepository) {
        self.repository = repository
    }

    deinit {
        observation?.cancel()
        for task in writes.values { task.cancel() }
    }

    func load() {
        guard observation == nil else { return }

        generation += 1
        let current = generation
        state.content = .loading

        observation = Task { [weak self, repository] in
            do {
                let stream = await repository.observeFavorites()

                for try await items in stream {
                    try Task.checkCancellation()
                    guard let self, self.generation == current else { return }

                    self.state.content = .ready(items)
                    self.clearConfirmedWrites()
                }

                guard !Task.isCancelled, let self, self.generation == current else { return }

                self.state.content = .readFailed
                self.observation = nil
                self.clearConfirmedWrites()
            } catch {
                guard !Task.isCancelled, let self, self.generation == current else { return }

                self.state.content = .readFailed
                self.observation = nil
                self.clearConfirmedWrites()
            }
        }
    }

    func retryLoading() {
        guard state.content == .readFailed else { return }

        load()
    }

    @discardableResult
    func setSaved(_ snapshot: RepositorySummary, saved: Bool) -> Task<Void, Never>? {
        let id = snapshot.id

        guard case .ready(let items) = state.content, !state.pendingIDs.contains(id),
            items.contains(where: { $0.id == id }) != saved
        else { return nil }

        state.pendingIDs.insert(id)
        state.failedIDs.remove(id)
        targets[id] = saved

        let task = Task { [weak self, repository] in
            do {
                if saved {
                    try await repository.save(snapshot)
                } else {
                    try await repository.remove(repositoryID: id)
                }

                guard let self else { return }

                self.finished.insert(id)
                self.clearConfirmedWrites()
            } catch {
                guard let self else { return }

                self.state.pendingIDs.remove(id)
                self.targets[id] = nil
                self.finished.remove(id)

                if !Task.isCancelled && !(error is CancellationError) {
                    self.state.failedIDs.insert(id)
                }
            }

            self?.writes[id] = nil
        }
        writes[id] = task

        return task
    }

    private func clearConfirmedWrites() {
        for id in finished {
            let confirmed: Bool

            switch state.content {
            case .ready(let items): confirmed = items.contains { $0.id == id } == targets[id]
            case .readFailed: confirmed = true
            case .loading: confirmed = false
            }

            if confirmed {
                state.pendingIDs.remove(id)
                targets[id] = nil
                finished.remove(id)
            }
        }
    }
}
