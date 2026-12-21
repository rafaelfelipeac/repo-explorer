import Testing

@testable import RepoExplorer

@Suite("Saved Details fallback", .timeLimit(.minutes(1)))
@MainActor
struct OfflineDetailsTests {
    @Test(arguments: [RepositoryFailure.connectivity, .timeout])
    func usesSavedMetadataOnlyAfterAnEligibleNetworkFailure(failure: RepositoryFailure) async throws
    {
        let repository = ControlledDetailsRepository()
        let favorites = ControlledFavoritesRepository(snapshot: DetailsFixtures.item)
        let model = DetailsViewModel(
            repositoryID: 123, repository: repository, favorites: favorites)

        let task = try #require(model.load())
        await repository.waitForRequests(1)

        #expect(await favorites.snapshotIDs.isEmpty)

        await repository.fail(0, with: failure)
        await task.value

        #expect(model.state == .loaded(DetailsFixtures.item, source: .saved))
        #expect(await favorites.snapshotIDs == [123])

        let retry = try #require(model.retry())
        await repository.waitForRequests(2)
        await repository.succeed(1, with: DetailsFixtures.item)
        await retry.value

        #expect(model.state == .loaded(DetailsFixtures.item))
        #expect(await favorites.snapshotIDs == [123])
    }

    @Test(arguments: [
        RepositoryFailure.http(status: 404), .http(status: 503), .invalidResponse,
        .rateLimited(retryAt: .distantFuture), .unexpected,
    ])
    func otherFailuresNeverUseSavedMetadata(failure: RepositoryFailure) async throws {
        let repository = ControlledDetailsRepository()
        let favorites = ControlledFavoritesRepository(snapshot: DetailsFixtures.item)
        let model = DetailsViewModel(
            repositoryID: 123, repository: repository, favorites: favorites)
        let task = try #require(model.load())
        await repository.waitForRequests(1)
        await repository.fail(0, with: failure)
        await task.value

        #expect(await favorites.snapshotIDs.isEmpty)
        #expect(model.state == (failure == .http(status: 404) ? .notFound : .failure(failure)))
    }

    @Test(arguments: [false, true])
    func missingOrUnreadableSnapshotKeepsTheOriginalNetworkFailure(readFails: Bool) async throws {
        let repository = ControlledDetailsRepository()
        let favorites = ControlledFavoritesRepository(snapshotFailure: readFails)
        let model = DetailsViewModel(
            repositoryID: 123, repository: repository, favorites: favorites)
        let task = try #require(model.load())
        await repository.waitForRequests(1)
        await repository.fail(0, with: RepositoryFailure.timeout)
        await task.value

        #expect(model.state == .failure(.timeout))
    }

    @Test
    func lateSnapshotCannotReplaceANewerLiveLoad() async throws {
        let repository = ControlledDetailsRepository()
        let favorites = ControlledFavoritesRepository(
            snapshot: DetailsFixtures.item, holdSnapshots: true)
        let model = DetailsViewModel(
            repositoryID: 123, repository: repository, favorites: favorites)
        let old = try #require(model.load())
        await repository.waitForRequests(1)
        await repository.fail(0, with: RepositoryFailure.connectivity)
        await favorites.waitForSnapshot()

        model.cancelLoading()
        let current = try #require(model.load())
        await repository.waitForRequests(2)
        await repository.succeed(1, with: DetailsFixtures.item)
        await current.value
        await favorites.finishSnapshot()
        await old.value

        #expect(model.state == .loaded(DetailsFixtures.item))
    }

    @Test
    func pendingSnapshotDoesNotRetainDetailsOwner() async throws {
        let repository = ControlledDetailsRepository()
        let favorites = ControlledFavoritesRepository(
            snapshot: DetailsFixtures.item, holdSnapshots: true)
        var model: DetailsViewModel? = DetailsViewModel(
            repositoryID: 123, repository: repository, favorites: favorites)
        weak let reference = model
        let task = try #require(model?.load())
        await repository.waitForRequests(1)
        await repository.fail(0, with: RepositoryFailure.timeout)
        await favorites.waitForSnapshot()
        model = nil

        #expect(reference == nil)

        await favorites.finishSnapshot()
        await task.value
    }

}
