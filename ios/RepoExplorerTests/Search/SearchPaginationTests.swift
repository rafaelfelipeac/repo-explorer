import Foundation
import Testing

@testable import RepoExplorer

@Suite("Search pagination and option coordination", .timeLimit(.minutes(1)))
@MainActor
struct SearchPaginationTests {
    @Test
    func selectingOptionsBeforeSearchDoesNotFetchAndUnchangedOptionsDoNothing() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        #expect(model.changeSort(.stars) == nil)
        #expect(model.changeLanguage(SearchLanguage("Swift")) == nil)
        #expect(await repository.requests.isEmpty)
        #expect(model.state.status == .idle)

        model.editQuery(" swift ")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)

        #expect(
            await repository.requests == [
                SearchRequest(
                    keyword: "swift",
                    options: SearchOptions(sort: .stars, language: SearchLanguage("Swift")))
            ])
        #expect(await repository.pages == [1])
        #expect(model.changeSort(.stars) == nil)
        #expect(model.changeLanguage(SearchLanguage("Swift")) == nil)

        await repository.succeed(0, with: [])
        await task.value
    }

    @Test
    func appendingDeduplicatesPreservesFirstValuesAndKeepsTheSubmittedRequest() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        let request = try await firstPage(model, repository)
        model.editQuery("kotlin")
        let task = try #require(model.loadNextPage(request))

        #expect(model.loadNextPage(request) == nil)
        #expect(model.retry() == nil)

        guard case .results(let loading) = model.state.status else {
            Issue.record("Results disappeared")
            return
        }

        #expect(loading.repositories == [SearchTestRepositories.swift])
        #expect(loading.pagination == .loading(page: 2))

        await repository.waitForRequests(2)

        #expect(await repository.queries == ["swift", "swift"])
        #expect(await repository.pages == [1, 2])

        await repository.succeed(
            1, with: [SearchTestRepositories.swift, SearchTestRepositories.kotlin], incomplete: true
        )
        await task.value

        guard case .results(let results) = model.state.status else {
            Issue.record("Missing results")
            return
        }

        #expect(
            results.repositories == [SearchTestRepositories.swift, SearchTestRepositories.kotlin])
        #expect(results.incomplete)
        #expect(results.pagination == .end)
        #expect(model.state.query == "kotlin")
        #expect(model.loadNextPage(request) == nil)
    }

    @Test
    func pageFailurePreservesRowsAndRetryTargetsTheFailedPage() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        let request = try await firstPage(model, repository)
        let task = try #require(model.loadNextPage(request))
        await repository.waitForRequests(2)

        await repository.fail(1, with: RepositoryFailure.timeout)
        await task.value

        guard case .results(let failed) = model.state.status else {
            Issue.record("Rows lost on failure")
            return
        }

        #expect(failed.repositories == [SearchTestRepositories.swift])
        #expect(failed.pagination == .failure(page: 2, failure: .timeout))
        #expect(model.state.nextPageRequest == nil)

        model.editQuery("another draft")
        let retry = try #require(model.retry())
        await repository.waitForRequests(3)

        #expect(await repository.pages == [1, 2, 2])
        #expect(await repository.queries == ["swift", "swift", "swift"])

        await repository.succeed(2, with: [], limitReached: true)
        await retry.value

        guard case .results(let results) = model.state.status else {
            Issue.record("Empty append erased rows")
            return
        }

        #expect(results.repositories == [SearchTestRepositories.swift])
        #expect(results.pagination == .limitReached)
        #expect(model.state.nextPageRequest == nil)
    }

    @Test(arguments: [false, true])
    func optionChangesCancelOldPagesAndRejectTheirLateResponses(oldFails: Bool) async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        let request = try await firstPage(model, repository)
        let old = try #require(model.loadNextPage(request))
        await repository.waitForRequests(2)
        model.editQuery("kotlin")
        let current = try #require(model.changeSort(.stars))

        #expect(model.state.query == "kotlin")
        #expect(model.loadNextPage(request) == nil)

        await repository.waitForRequests(3)

        #expect(await repository.pages == [1, 2, 1])
        #expect(await repository.requests.last?.keyword == "swift")
        #expect(await repository.requests.last?.options.sort == .stars)

        await repository.succeed(2, with: [SearchTestRepositories.kotlin], nextPage: 2)
        await current.value
        if oldFails {
            await repository.fail(1, with: RepositoryFailure.connectivity)
        } else {
            await repository.succeed(1, with: [SearchTestRepositories.swift])
        }

        await old.value

        guard case .results(let results) = model.state.status else {
            Issue.record("Lost new results")
            return
        }

        #expect(results.repositories == [SearchTestRepositories.kotlin])
        #expect(results.request.options.sort == .stars)
        #expect(model.loadNextPage(request) == nil)
    }

    @Test
    func oldVisibilitySignalsAreRejectedAfterRefreshingTheSameRequest() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        let old = try await firstPage(model, repository)
        let refresh = try #require(model.submit())
        await repository.waitForRequests(2)

        await repository.succeed(1, with: [SearchTestRepositories.swift], nextPage: 2)
        await refresh.value

        #expect(old.request == model.state.nextPageRequest?.request)
        #expect(old.generation != model.state.nextPageRequest?.generation)
        #expect(model.loadNextPage(old) == nil)
        #expect(await repository.pages == [1, 1])
    }

    @Test
    func cancellationRetainsLoadedPagesAndAllowsPagingAgain() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        let expected = try await firstPage(model, repository)
        let task = try #require(model.loadNextPage(expected))
        await repository.waitForRequests(2)
        model.cancelSearch()

        #expect(model.state.nextPageRequest == expected)

        await repository.succeed(1, with: [SearchTestRepositories.kotlin])
        await task.value

        guard case .results(let results) = model.state.status else {
            Issue.record("Rows lost on cancel")
            return
        }

        #expect(results.repositories == [SearchTestRepositories.swift])
        #expect(results.pagination == .available(page: 2))
    }

    @Test
    func pageCooldownBlocksAutomaticAndManualRequestsUntilTheDeadline() async throws {
        let clock = PagingClock()
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository, now: { clock.date })

        let expected = try await firstPage(model, repository)
        let task = try #require(model.loadNextPage(expected))
        await repository.waitForRequests(2)
        let deadline = clock.date.addingTimeInterval(60)

        await repository.fail(1, with: RepositoryFailure.rateLimited(retryAt: deadline))
        await task.value

        #expect(model.state.retryAllowedAt == deadline)
        #expect(model.retry() == nil)
        #expect(model.loadNextPage(expected) == nil)
        #expect(await repository.pages == [1, 2])

        clock.advance(60)
        let retry = try #require(model.retry())
        await repository.waitForRequests(3)

        await repository.succeed(2, with: [], incomplete: true)
        await retry.value

        guard case .results(let results) = model.state.status else {
            Issue.record("Rows lost")
            return
        }

        #expect(results.incomplete)
        #expect(model.state.retryAllowedAt == nil)
    }

    @Test
    func changingLanguageRestartsSubmittedSearchAndExplicitSubmitUsesDraft() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)
        _ = try await firstPage(model, repository)

        model.editQuery("kotlin")
        let option = try #require(model.changeLanguage(SearchLanguage("Common Lisp")))
        await repository.waitForRequests(2)

        #expect(await repository.requests.last?.keyword == "swift")
        #expect(await repository.requests.last?.options.language?.name == "Common Lisp")

        await repository.succeed(1, with: [])
        await option.value

        let submit = try #require(model.submit())
        await repository.waitForRequests(3)

        #expect(await repository.requests.last?.keyword == "kotlin")
        #expect(await repository.requests.last?.options.language?.name == "Common Lisp")

        await repository.succeed(2, with: [])
        await submit.value
    }

    private func firstPage(_ model: SearchViewModel, _ repository: ControlledRepositorySearch)
        async throws -> SearchPageRequest
    {
        model.editQuery("swift")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)

        await repository.succeed(0, with: [SearchTestRepositories.swift], nextPage: 2)
        await task.value

        return try #require(model.state.nextPageRequest)
    }
}

private final class PagingClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value = Date(timeIntervalSince1970: 1_800_000_000)
    var date: Date { lock.withLock { value } }
    func advance(_ seconds: TimeInterval) { lock.withLock { value.addTimeInterval(seconds) } }
}
