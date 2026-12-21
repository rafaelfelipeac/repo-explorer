import Observation
import Testing

@testable import RepoExplorer

@Suite("Shared favorite state and writes", .timeLimit(.minutes(1)))
@MainActor
struct FavoritesViewModelTests {
    @Test
    func loadsOnceAndRejectsActionsUntilFavoritesAreKnown() async {
        let repository = ControlledFavoritesRepository()
        let model = FavoritesViewModel(repository: repository)

        #expect(model.setSaved(DetailsFixtures.item, saved: true) == nil)

        model.load()
        model.load()
        await ready(model)

        #expect(await repository.observationCount == 1)
        #expect(model.state.content == .ready([]))
    }

    @Test(arguments: [false, true])
    func pendingEndsOnlyAfterBothWriteAndObservationConfirmTheChange(emitFirst: Bool) async throws {
        let repository = ControlledFavoritesRepository()
        let model = FavoritesViewModel(repository: repository)
        model.load()
        await ready(model)

        let task = try #require(model.setSaved(DetailsFixtures.item, saved: true))
        await repository.waitForWrites(1)

        #expect(
            model.state.favorite(for: 123) == .ready(saved: false, pending: true, failed: false))
        #expect(model.setSaved(DetailsFixtures.item, saved: true) == nil)
        #expect(model.setSaved(DetailsFixtures.item, saved: false) == nil)

        if emitFirst {
            await repository.publish([DetailsFixtures.item])
            await wait(model) { $0.content == .ready([DetailsFixtures.item]) }
        } else {
            await repository.finishWrite(0)
            await task.value
        }

        #expect(model.state.pendingIDs == [123])

        if emitFirst {
            await repository.finishWrite(0)
            await task.value
        } else {
            await repository.publish([DetailsFixtures.item])
        }
        await wait(model) { $0.pendingIDs.isEmpty }

        #expect(
            model.state.favorite(for: 123) == .ready(saved: true, pending: false, failed: false))
    }

    @Test
    func failurePreservesSavedStateAndCanRetryRemoval() async throws {
        let repository = ControlledFavoritesRepository(snapshot: DetailsFixtures.item)
        let model = FavoritesViewModel(repository: repository)
        model.load()
        await ready(model)

        let removal = try #require(model.setSaved(DetailsFixtures.item, saved: false))
        await repository.waitForWrites(1)
        await repository.finishWrite(0, fails: true)
        await removal.value

        #expect(model.state.favorite(for: 123) == .ready(saved: true, pending: false, failed: true))

        let retry = try #require(model.setSaved(DetailsFixtures.item, saved: false))

        #expect(model.state.failedIDs.isEmpty)

        await repository.waitForWrites(2)
        await repository.publish([])
        await repository.finishWrite(1)
        await retry.value
        await wait(model) { $0.pendingIDs.isEmpty }

        #expect(model.state.content == .ready([]))
    }

    @Test
    func differentRepositoriesCanBePendingIndependently() async throws {
        let repository = ControlledFavoritesRepository()
        let model = FavoritesViewModel(repository: repository)
        model.load()
        await ready(model)

        let first = try #require(model.setSaved(SearchTestRepositories.swift, saved: true))
        let second = try #require(model.setSaved(SearchTestRepositories.kotlin, saved: true))
        await repository.waitForWrites(2)

        #expect(model.state.pendingIDs == [100, 200])

        await repository.publish([SearchTestRepositories.swift, SearchTestRepositories.kotlin])
        await repository.finishWrite(0)
        await repository.finishWrite(1)
        await first.value
        await second.value
        await wait(model) { $0.pendingIDs.isEmpty }

        #expect(
            model.state.content
                == .ready([SearchTestRepositories.swift, SearchTestRepositories.kotlin]))
    }

    @Test
    func readFailureBlocksWritesAndRetryRestoresObservation() async {
        let repository = ControlledFavoritesRepository()
        let model = FavoritesViewModel(repository: repository)
        model.load()
        await ready(model)
        await repository.failObservation()
        await wait(model) { $0.content == .readFailed }

        #expect(model.setSaved(DetailsFixtures.item, saved: true) == nil)
        #expect(model.state.favorite(for: 123) == .unavailable)

        model.retryLoading()
        await ready(model)

        #expect(await repository.observationCount == 2)
        #expect(model.state.content == .ready([]))
    }

    @Test
    func observationAndPendingWriteDoNotRetainTheirOwner() async throws {
        let repository = ControlledFavoritesRepository()
        var model: FavoritesViewModel? = FavoritesViewModel(repository: repository)
        weak let reference = model
        model?.load()
        await ready(try #require(model))

        let task = try #require(model?.setSaved(DetailsFixtures.item, saved: true))
        await repository.waitForWrites(1)
        model = nil

        #expect(reference == nil)

        await repository.finishWrite(0)
        await task.value
    }

    private func ready(_ model: FavoritesViewModel) async {
        await wait(model) { if case .ready = $0.content { true } else { false } }
    }

    private func wait(_ model: FavoritesViewModel, until predicate: (FavoritesUiState) -> Bool)
        async
    {
        while !predicate(model.state) {
            await withCheckedContinuation { continuation in
                withObservationTracking {
                    _ = model.state
                } onChange: {
                    continuation.resume()
                }
            }
        }
    }
}
