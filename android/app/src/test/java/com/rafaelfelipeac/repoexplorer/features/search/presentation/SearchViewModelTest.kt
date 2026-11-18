package com.rafaelfelipeac.repoexplorer.features.search.presentation

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.search.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchLanguage
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOptions
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOutcome
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchSort
import java.time.Clock
import java.time.Instant
import java.time.ZoneId
import java.time.ZoneOffset
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class SearchViewModelTest {
    private val repository = ControlledSearch()
    private val clock = MutableClock()
    private val model = SearchViewModel(repository, clock)

    @Before
    fun setUp() {
        Dispatchers.setMain(StandardTestDispatcher())
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun blankInputShowsValidationWithoutRequesting() = runTest {
        model.submit("   ")
        runCurrent()

        assertTrue(model.state.value.queryRequired)
        assertEquals(SearchStatus.Idle, model.state.value.status)
        assertTrue(repository.requests.isEmpty())

        model.onAction(SearchAction.EditQuery("kotlin"))
        assertFalse(model.state.value.queryRequired)
    }

    @Test
    fun submitsTrimmedQueryOnceAndRendersResults() = runTest {
        model.submit("  kotlin  ")
        model.onAction(SearchAction.Submit)
        assertEquals(SearchStatus.Loading(SearchRequest("kotlin")), model.state.value.status)
        runCurrent()
        assertEquals(listOf("kotlin"), repository.requests.map { it.query })

        val results = listOf(RepositorySummary(42, "sample", "owner", null, "Kotlin", 1, 0, null, null))
        repository.complete(0, SearchOutcome.Found(results, incomplete = false))
        runCurrent()

        assertEquals(SearchStatus.Results(SearchRequest("kotlin"), results, incomplete = false), model.state.value.status)
    }

    @Test
    fun distinguishesCompleteAndIncompleteEmptyResults() = runTest {
        model.submit("empty")
        runCurrent()
        repository.complete(0, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()
        assertEquals(SearchStatus.Empty(SearchRequest("empty"), incomplete = false), model.state.value.status)

        model.submit("partial")
        runCurrent()
        repository.complete(1, SearchOutcome.Found(emptyList(), incomplete = true))
        runCurrent()
        assertEquals(SearchStatus.Empty(SearchRequest("partial"), incomplete = true), model.state.value.status)
    }

    @Test
    fun retryRepeatsTheFailedQueryEvenIfTheDraftHasChanged() = runTest {
        model.submit("original")
        runCurrent()
        repository.complete(0, SearchOutcome.Failed(RepositoryFailure.Timeout))
        runCurrent()
        assertEquals(SearchStatus.Error(SearchRequest("original"), RepositoryFailure.Timeout), model.state.value.status)

        model.onAction(SearchAction.EditQuery("different draft"))
        model.onAction(SearchAction.Retry)
        runCurrent()
        assertEquals(listOf("original", "original"), repository.requests.map { it.query })
        assertEquals("different draft", model.state.value.query)

        repository.complete(1, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()
        assertEquals(SearchStatus.Empty(SearchRequest("original"), incomplete = false), model.state.value.status)
    }

    @Test
    fun ignoresLateResultsAndErrorsEvenWhenTheLatestQueryMatchesAnOlderRequest() = runTest {
        model.submit("kotlin")
        runCurrent()
        model.submit("swift")
        runCurrent()
        model.submit("kotlin")
        runCurrent()

        val latest = listOf(RepositorySummary(2, "latest", "owner", null, "Kotlin", 10, 0, null, null))
        repository.complete(2, SearchOutcome.Found(latest, incomplete = false))
        repository.complete(0, SearchOutcome.Found(emptyList(), incomplete = false))
        repository.complete(1, SearchOutcome.Failed(RepositoryFailure.Connectivity))
        runCurrent()

        assertEquals(SearchStatus.Results(SearchRequest("kotlin"), latest, incomplete = false), model.state.value.status)
    }

    @Test
    fun enforcesRateLimitAcrossQueriesUntilTheServerAllowsAnotherAttempt() = runTest {
        model.submit("original")
        runCurrent()
        val retryAt = clock.instant().plusSeconds(90)
        repository.complete(0, SearchOutcome.Failed(RepositoryFailure.RateLimited(retryAt)))
        runCurrent()

        model.onAction(SearchAction.Retry)
        model.submit("different")
        runCurrent()
        assertEquals(SearchStatus.Error(SearchRequest("different"), RepositoryFailure.RateLimited(retryAt)), model.state.value.status)
        assertEquals(1, repository.requests.size)

        clock.now = retryAt
        model.onAction(SearchAction.Submit)
        runCurrent()
        repository.complete(1, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()

        assertEquals(listOf("original", "different"), repository.requests.map { it.query })
        assertEquals(SearchStatus.Empty(SearchRequest("different"), incomplete = false), model.state.value.status)
    }

    @Test
    fun preservesResultsOnPageFailureAndRetriesTheSamePageWithoutDuplicates() = runTest {
        val firstPage = listOf(repositorySummary(1), repositorySummary(2))
        model.submit("kotlin")
        runCurrent()
        repository.complete(0, SearchOutcome.Found(firstPage, incomplete = false, nextPage = 2))
        runCurrent()

        model.onAction(SearchAction.EditQuery("unsubmitted draft"))
        model.onAction(SearchAction.LoadNextPage)
        model.onAction(SearchAction.LoadNextPage)
        runCurrent()
        assertEquals(listOf("kotlin" to 1, "kotlin" to 2), repository.requests.map { it.query to it.page })
        assertEquals(SearchStatus.Results(SearchRequest("kotlin"), firstPage, false, SearchPagination.Loading), model.state.value.status)

        val pageFailure = RepositoryFailure.Http(403)
        repository.complete(1, SearchOutcome.Failed(pageFailure))
        runCurrent()
        val failure = SearchPagination.Error(2, pageFailure)
        assertEquals(SearchStatus.Results(SearchRequest("kotlin"), firstPage, false, failure), model.state.value.status)

        model.onAction(SearchAction.LoadNextPage)
        model.onAction(SearchAction.Retry)
        runCurrent()
        assertEquals(listOf(1, 2, 2), repository.requests.map { it.page })

        val third = repositorySummary(3)
        repository.complete(2, SearchOutcome.Found(listOf(firstPage.last(), third), incomplete = true))
        runCurrent()
        model.onAction(SearchAction.LoadNextPage)
        runCurrent()
        assertEquals(SearchStatus.Results(SearchRequest("kotlin"), firstPage + third, incomplete = true), model.state.value.status)
        assertEquals(3, repository.requests.size)
    }

    @Test
    fun newQueryStartsAtPageOneAndDiscardsAnUncancellablePageResponse() = runTest {
        model.submit("kotlin")
        runCurrent()
        repository.complete(0, SearchOutcome.Found(listOf(repositorySummary(1)), incomplete = false, nextPage = 2))
        runCurrent()
        model.onAction(SearchAction.LoadNextPage)
        runCurrent()

        model.submit("swift")
        runCurrent()
        assertEquals(listOf("kotlin" to 1, "kotlin" to 2, "swift" to 1), repository.requests.map { it.query to it.page })
        val latest = listOf(repositorySummary(3))
        repository.complete(2, SearchOutcome.Found(latest, incomplete = false))
        repository.complete(1, SearchOutcome.Found(listOf(repositorySummary(2)), incomplete = true, nextPage = 3))
        runCurrent()
        assertEquals(SearchStatus.Results(SearchRequest("swift"), latest, incomplete = false), model.state.value.status)
    }

    @Test
    fun pageRetryWaitsForTheRateLimitToReset() = runTest {
        val results = listOf(repositorySummary(1))
        model.submit("kotlin")
        runCurrent()
        repository.complete(0, SearchOutcome.Found(results, incomplete = false, nextPage = 2))
        runCurrent()
        model.onAction(SearchAction.LoadNextPage)
        runCurrent()

        val failure = RepositoryFailure.RateLimited(clock.instant().plusSeconds(30))
        repository.complete(1, SearchOutcome.Failed(failure))
        runCurrent()
        model.onAction(SearchAction.Retry)
        runCurrent()
        assertEquals(2, repository.requests.size)
        assertEquals(
            SearchStatus.Results(SearchRequest("kotlin"), results, false, SearchPagination.Error(2, failure)),
            model.state.value.status,
        )

        clock.now = requireNotNull(failure.retryAt)
        model.onAction(SearchAction.Retry)
        runCurrent()
        assertEquals(listOf(1, 2, 2), repository.requests.map { it.page })
        repository.complete(2, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()
        assertEquals(SearchStatus.Results(SearchRequest("kotlin"), results, incomplete = false), model.state.value.status)
    }

    @Test
    fun configuresSearchBeforeSubmissionAndKeepsItsSettingsOnRetryAndNextPage() = runTest {
        val language = requireNotNull(SearchLanguage.parse("  C++  "))
        val configured = SearchRequest("compiler", SearchOptions(SearchSort.Stars, language))
        model.onAction(SearchAction.EditQuery("compiler"))
        model.onAction(SearchAction.ChangeSort(SearchSort.Stars))
        model.onAction(SearchAction.ChangeLanguage(language))
        runCurrent()

        assertTrue(repository.requests.isEmpty())
        model.onAction(SearchAction.Submit)
        runCurrent()
        repository.complete(0, SearchOutcome.Failed(RepositoryFailure.Connectivity))
        runCurrent()
        model.onAction(SearchAction.Retry)
        runCurrent()
        repository.complete(1, SearchOutcome.Found(listOf(repositorySummary(1)), incomplete = false, nextPage = 2))
        runCurrent()
        model.onAction(SearchAction.LoadNextPage)
        runCurrent()
        repository.complete(2, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()

        assertEquals(listOf(1, 1, 2), repository.requests.map { it.page })
        assertEquals(List(3) { configured }, repository.requests.map { it.search })
    }

    @Test
    fun changingOptionsRestartsTheSubmittedKeywordAndDropsSupersededPages() = runTest {
        val keyword = "notebook"
        val language = requireNotNull(SearchLanguage.parse("Jupyter Notebook"))
        val updated = SearchRequest(keyword, SearchOptions(SearchSort.Updated))
        val filtered = SearchRequest(keyword, updated.options.copy(language = language))
        model.submit(keyword)
        runCurrent()
        repository.complete(0, SearchOutcome.Found(listOf(repositorySummary(1)), incomplete = false, nextPage = 2))
        runCurrent()
        model.onAction(SearchAction.LoadNextPage)
        runCurrent()
        model.onAction(SearchAction.EditQuery("unsubmitted draft"))
        model.onAction(SearchAction.ChangeSort(SearchSort.Updated))
        runCurrent()
        model.onAction(SearchAction.ChangeLanguage(language))
        model.onAction(SearchAction.ChangeLanguage(language))
        runCurrent()

        val latest = listOf(repositorySummary(4))
        repository.complete(3, SearchOutcome.Found(latest, incomplete = false))
        repository.complete(2, SearchOutcome.Failed(RepositoryFailure.Connectivity))
        repository.complete(1, SearchOutcome.Found(listOf(repositorySummary(2)), incomplete = false))
        runCurrent()
        assertEquals("unsubmitted draft", model.state.value.query)
        assertEquals(SearchStatus.Results(filtered, latest, incomplete = false), model.state.value.status)
        assertEquals(listOf(1, 2, 1, 1), repository.requests.map { it.page })
        assertEquals(
            listOf(SearchRequest(keyword), SearchRequest(keyword), updated, filtered),
            repository.requests.map { it.search },
        )
    }

    private fun repositorySummary(id: Long) =
        RepositorySummary(id, "repository-$id", "owner", null, "Kotlin", 0, 0, null, null)

    private fun SearchViewModel.submit(query: String) {
        onAction(SearchAction.EditQuery(query))
        onAction(SearchAction.Submit)
    }

    private class ControlledSearch : RepositorySearch {
        val requests = mutableListOf<Request>()

        override suspend fun search(request: SearchRequest, page: Int): SearchOutcome = suspendCoroutine { continuation ->
            requests += Request(request, page, continuation)
        }

        fun complete(index: Int, outcome: SearchOutcome) {
            requests[index].continuation.resume(outcome)
        }

        data class Request(
            val search: SearchRequest,
            val page: Int,
            val continuation: Continuation<SearchOutcome>,
        ) {
            val query: String get() = search.keyword
        }
    }

    private class MutableClock : Clock() {
        var now: Instant = Instant.parse("2026-11-15T17:00:00Z")

        override fun instant(): Instant = now
        override fun getZone(): ZoneId = ZoneOffset.UTC
        override fun withZone(zone: ZoneId): Clock = Clock.fixed(now, zone)
    }
}
