import Testing

@testable import RepoExplorer

@Suite("Details state and lifetime", .timeLimit(.minutes(1)))
@MainActor
struct DetailsViewModelTests {
    @Test
    func loadsOnEntryOnceAndKeepsLoadedContentOnReappearance() async throws {
        let repository = ControlledDetailsRepository()
        let model = DetailsViewModel(repositoryID: 123, repository: repository)

        #expect(model.state == .loading)
        #expect(await repository.requests.isEmpty)

        let task = try #require(model.load())

        #expect(model.load() == nil)

        await repository.waitForRequests(1)

        #expect(await repository.requests == [123])

        await repository.succeed(0, with: DetailsFixtures.item)
        await task.value

        #expect(model.state == .loaded(DetailsFixtures.item))

        model.cancelLoading()

        #expect(model.load() == nil)
        #expect(model.retry() == nil)
        #expect(await repository.requests == [123])
    }

    @Test(arguments: [
        RepositoryFailure.connectivity, .timeout, .invalidResponse, .http(status: 503), .unexpected,
    ])
    func failureCanRetryTheSameID(failure: RepositoryFailure) async throws {
        let repository = ControlledDetailsRepository()
        let model = DetailsViewModel(repositoryID: 123, repository: repository)

        let first = try #require(model.load())
        await repository.waitForRequests(1)

        await repository.fail(0, with: failure)
        await first.value

        #expect(model.state == .failure(failure))

        let retry = try #require(model.retry())

        #expect(model.state == .loading)
        #expect(model.retry() == nil)

        await repository.waitForRequests(2)

        #expect(await repository.requests == [123, 123])

        await repository.succeed(1, with: DetailsFixtures.item)
        await retry.value

        #expect(model.state == .loaded(DetailsFixtures.item))
    }

    @Test(arguments: [404, 403, 422])
    func unavailableAndClientFailuresDoNotOfferRetry(status: Int) async throws {
        let repository = ControlledDetailsRepository()
        let model = DetailsViewModel(repositoryID: 123, repository: repository)

        let task = try #require(model.load())
        await repository.waitForRequests(1)

        await repository.fail(0, with: RepositoryFailure.http(status: status))
        await task.value

        #expect(model.state == (status == 404 ? .notFound : .failure(.http(status: status))))
        #expect(model.retry() == nil)
    }

    @Test(arguments: [false, true])
    func poppedDestinationRejectsLateResponsesAndCanRestart(cancelledRequestFails: Bool)
        async throws
    {
        let repository = ControlledDetailsRepository()
        let model = DetailsViewModel(repositoryID: 123, repository: repository)

        let old = try #require(model.load())
        await repository.waitForRequests(1)
        model.cancelLoading()
        let current = try #require(model.load())
        await repository.waitForRequests(2)

        await repository.succeed(1, with: DetailsFixtures.item)
        await current.value
        if cancelledRequestFails {
            await repository.fail(0, with: RepositoryFailure.connectivity)
        } else {
            await repository.succeed(0, with: SearchTestRepositories.swift)
        }

        await old.value

        #expect(model.state == .loaded(DetailsFixtures.item))
        #expect(await repository.cancelled == [123])
    }

    @Test
    func activeRequestDoesNotRetainItsOwner() async throws {
        let repository = ControlledDetailsRepository()
        var model: DetailsViewModel? = DetailsViewModel(repositoryID: 123, repository: repository)
        weak let reference = model

        let task = try #require(model?.load())
        await repository.waitForRequests(1)
        model = nil

        #expect(reference == nil)

        await repository.succeed(0, with: DetailsFixtures.item)
        await task.value

        #expect(await repository.cancelled == [123])
    }

    @Test
    func mismatchedDependencyResultCannotDisplayAnotherRepository() async throws {
        let repository = ControlledDetailsRepository()
        let model = DetailsViewModel(repositoryID: 999, repository: repository)

        let task = try #require(model.load())
        await repository.waitForRequests(1)

        await repository.succeed(0, with: DetailsFixtures.item)
        await task.value

        #expect(model.state == .failure(.invalidResponse))
    }

    @Test
    func cancellationStaysOutOfTheErrorUI() async throws {
        let repository = ControlledDetailsRepository()
        let model = DetailsViewModel(repositoryID: 123, repository: repository)

        let task = try #require(model.load())
        await repository.waitForRequests(1)

        await repository.fail(0, with: CancellationError())
        await task.value

        #expect(model.state == .loading)
        #expect(!model.state.canRetry)
    }
}
