import Foundation
import Testing

@testable import RepoExplorer

@Suite("Search state and request coordination", .timeLimit(.minutes(1)))
@MainActor
struct SearchViewModelTests {
    @Test
    func startsIdleWithoutRequestingData() async {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        #expect(model.state == SearchUiState())
        #expect(await repository.queries.isEmpty)
    }

    @Test(arguments: ["", " ", "\n\t "])
    func blankSubmissionShowsValidationWithoutARequest(query: String) async {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery(query)

        #expect(model.submit() == nil)
        #expect(model.state.queryRequired)
        #expect(model.state.status == .idle)
        #expect(await repository.queries.isEmpty)
    }

    @Test
    func editingClearsValidationWithoutSubmitting() async {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.submit()
        model.editQuery("swift")

        #expect(!model.state.queryRequired)
        #expect(model.state.query == "swift")
        #expect(await repository.queries.isEmpty)
    }

    @Test
    func submissionTrimsTheRequestAndKeepsTheDraft() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("  swift\n")
        let task = try #require(model.submit())

        #expect(model.state.status == .loading(request: SearchRequest(keyword: "swift")))
        #expect(model.state.isSubmittingDraft)

        await repository.waitForRequests(1)

        #expect(await repository.queries == ["swift"])

        await repository.succeed(0, with: [SearchTestRepositories.swift])
        await task.value

        #expect(model.state.query == "  swift\n")
        #expect(
            model.state.status
                == .results(
                    SearchResults(
                        request: SearchRequest(keyword: "swift"),
                        repositories: [SearchTestRepositories.swift])))
        #expect(!model.state.isSubmittingDraft)

        model.editQuery("kotlin")

        #expect(
            model.state.status
                == .results(
                    SearchResults(
                        request: SearchRequest(keyword: "swift"),
                        repositories: [SearchTestRepositories.swift])))
        #expect(await repository.queries == ["swift"])
    }

    @Test
    func anEmptyResponseHasAnExplicitState() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("missing")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)

        await repository.succeed(0, with: [])
        await task.value

        #expect(model.state.status == .empty(request: SearchRequest(keyword: "missing")))
    }

    @Test
    func failureCanRetryTheSubmittedQueryAfterTheDraftChanges() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery(" swift ")
        let first = try #require(model.submit())
        await repository.waitForRequests(1)

        await repository.fail(0, with: RepositoryFailure.connectivity)
        await first.value

        #expect(
            model.state.status
                == .failure(request: SearchRequest(keyword: "swift"), failure: .connectivity))

        model.editQuery("kotlin")
        let retry = try #require(model.retry())

        #expect(model.state.status == .loading(request: SearchRequest(keyword: "swift")))
        #expect(!model.state.isSubmittingDraft)
        #expect(model.retry() == nil)

        await repository.waitForRequests(2)

        #expect(await repository.queries == ["swift", "swift"])

        await repository.succeed(1, with: [SearchTestRepositories.swift])
        await retry.value

        #expect(model.state.query == "kotlin")
        #expect(
            model.state.status
                == .results(
                    SearchResults(
                        request: SearchRequest(keyword: "swift"),
                        repositories: [SearchTestRepositories.swift])))
    }

    @Test
    func unexpectedErrorsBecomeSafeFailureValues() async throws {
        enum InternalFailure: Error { case unexpected }
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)

        await repository.fail(0, with: InternalFailure.unexpected)
        await task.value

        #expect(
            model.state.status
                == .failure(request: SearchRequest(keyword: "swift"), failure: .unexpected))
    }

    @Test
    func duplicateActiveSubmissionsAreIgnoredButRefreshIsAllowed() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let first = try #require(model.submit())
        await repository.waitForRequests(1)
        model.editQuery("  swift ")

        #expect(model.state.isSubmittingDraft)
        #expect(model.submit() == nil)
        #expect(await repository.queries == ["swift"])

        await repository.succeed(0, with: [SearchTestRepositories.swift])
        await first.value

        let refresh = try #require(model.submit())
        await repository.waitForRequests(2)

        #expect(await repository.queries == ["swift", "swift"])

        await repository.succeed(1, with: [])
        await refresh.value

        #expect(model.state.status == .empty(request: SearchRequest(keyword: "swift")))
    }

    @Test(arguments: [false, true])
    func supersededResponsesCannotReplaceTheLatestResults(oldRequestFails: Bool) async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let old = try #require(model.submit())
        await repository.waitForRequests(1)
        model.editQuery("kotlin")
        let current = try #require(model.submit())

        #expect(model.state.status == .loading(request: SearchRequest(keyword: "kotlin")))

        await repository.waitForRequests(2)

        await repository.succeed(1, with: [SearchTestRepositories.kotlin])
        await current.value

        if oldRequestFails {
            await repository.fail(0, with: RepositoryFailure.connectivity)
        } else {
            await repository.succeed(0, with: [SearchTestRepositories.swift])
        }

        await old.value

        #expect(
            model.state.status
                == .results(
                    SearchResults(
                        request: SearchRequest(keyword: "kotlin"),
                        repositories: [SearchTestRepositories.kotlin])))
        #expect(await repository.cancelledQueries == ["swift"])
    }

    @Test
    func blankSubmissionDoesNotCancelAnAlreadyActiveSearch() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)
        model.editQuery(" ")

        #expect(model.submit() == nil)
        #expect(model.state.queryRequired)
        #expect(model.state.status == .loading(request: SearchRequest(keyword: "swift")))

        await repository.succeed(0, with: [SearchTestRepositories.swift])
        await task.value

        #expect(model.state.queryRequired)
        #expect(
            model.state.status
                == .results(
                    SearchResults(
                        request: SearchRequest(keyword: "swift"),
                        repositories: [SearchTestRepositories.swift])))
        #expect(await repository.cancelledQueries.isEmpty)
    }

    @Test
    func cancellationIsNotDisplayedAsAnError() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)

        await repository.fail(0, with: CancellationError())
        await task.value

        #expect(model.state.status == .idle)
    }

    @Test
    func leavingTheFeatureCancelsWorkAndRejectsItsLateResult() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)
        model.cancelSearch()

        #expect(model.state.status == .idle)

        await repository.succeed(0, with: [SearchTestRepositories.swift])
        await task.value

        #expect(model.state.status == .idle)
        #expect(await repository.cancelledQueries == ["swift"])
    }

    @Test
    func anActiveRequestDoesNotKeepItsViewModelAlive() async throws {
        let repository = ControlledRepositorySearch()
        var model: SearchViewModel? = SearchViewModel(repository: repository)
        weak let reference = model

        model?.editQuery("swift")
        let task = try #require(model?.submit())
        await repository.waitForRequests(1)
        model = nil

        #expect(reference == nil)

        await repository.succeed(0, with: [SearchTestRepositories.swift])
        await task.value

        #expect(await repository.cancelledQueries == ["swift"])
    }

    @Test(arguments: [false, true])
    func incompleteResponsesRemainLabeledWithOrWithoutItems(empty: Bool) async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)
        let items = empty ? [] : [SearchTestRepositories.swift]

        await repository.succeed(0, with: items, incomplete: true)
        await task.value

        #expect(
            model.state.status
                == (empty
                    ? .empty(request: SearchRequest(keyword: "swift"), incomplete: true)
                    : .results(
                        SearchResults(
                            request: SearchRequest(keyword: "swift"), repositories: items,
                            incomplete: true))))
    }

    @Test
    func rateLimitPreservesTheDeadlineWhenTheDraftChanges() async throws {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        model.editQuery("swift")
        let task = try #require(model.submit())
        await repository.waitForRequests(1)
        let deadline = Date(timeIntervalSince1970: 1_800_000_000)

        await repository.fail(0, with: RepositoryFailure.rateLimited(retryAt: deadline))
        await task.value

        model.editQuery("kotlin")

        #expect(model.state.retryAllowedAt == deadline)
        #expect(
            model.state.status
                == .failure(
                    request: SearchRequest(keyword: "swift"),
                    failure: .rateLimited(retryAt: deadline))
        )
    }

    @Test
    func retryWithoutAFailureDoesNothing() async {
        let repository = ControlledRepositorySearch()
        let model = SearchViewModel(repository: repository)

        #expect(model.retry() == nil)
        #expect(await repository.queries.isEmpty)
    }
}
