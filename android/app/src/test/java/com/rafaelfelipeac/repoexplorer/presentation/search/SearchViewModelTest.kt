package com.rafaelfelipeac.repoexplorer.presentation.search

import com.rafaelfelipeac.repoexplorer.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import com.rafaelfelipeac.repoexplorer.domain.SearchFailure
import com.rafaelfelipeac.repoexplorer.domain.SearchOutcome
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
        assertEquals(SearchStatus.Loading("kotlin"), model.state.value.status)
        runCurrent()
        assertEquals(listOf("kotlin"), repository.requests.map { it.query })

        val results = listOf(RepositorySummary(42, "sample", "owner", null, "Kotlin", 1, 0, null, null))
        repository.complete(0, SearchOutcome.Found(results, incomplete = false))
        runCurrent()

        assertEquals(SearchStatus.Results("kotlin", results, incomplete = false), model.state.value.status)
    }

    @Test
    fun distinguishesCompleteAndIncompleteEmptyResults() = runTest {
        model.submit("empty")
        runCurrent()
        repository.complete(0, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()
        assertEquals(SearchStatus.Empty("empty", incomplete = false), model.state.value.status)

        model.submit("partial")
        runCurrent()
        repository.complete(1, SearchOutcome.Found(emptyList(), incomplete = true))
        runCurrent()
        assertEquals(SearchStatus.Empty("partial", incomplete = true), model.state.value.status)
    }

    @Test
    fun retryRepeatsTheFailedQueryEvenIfTheDraftHasChanged() = runTest {
        model.submit("original")
        runCurrent()
        repository.complete(0, SearchOutcome.Failed(SearchFailure.Timeout))
        runCurrent()
        assertEquals(SearchStatus.Error("original", SearchFailure.Timeout), model.state.value.status)

        model.onAction(SearchAction.EditQuery("different draft"))
        model.onAction(SearchAction.Retry)
        runCurrent()
        assertEquals(listOf("original", "original"), repository.requests.map { it.query })
        assertEquals("different draft", model.state.value.query)

        repository.complete(1, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()
        assertEquals(SearchStatus.Empty("original", incomplete = false), model.state.value.status)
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
        repository.complete(1, SearchOutcome.Failed(SearchFailure.Connectivity))
        runCurrent()

        assertEquals(SearchStatus.Results("kotlin", latest, incomplete = false), model.state.value.status)
    }

    @Test
    fun enforcesRateLimitAcrossQueriesUntilTheServerAllowsAnotherAttempt() = runTest {
        model.submit("original")
        runCurrent()
        val retryAt = clock.instant().plusSeconds(90)
        repository.complete(0, SearchOutcome.Failed(SearchFailure.RateLimited(retryAt)))
        runCurrent()

        model.onAction(SearchAction.Retry)
        model.submit("different")
        runCurrent()
        assertEquals(SearchStatus.Error("different", SearchFailure.RateLimited(retryAt)), model.state.value.status)
        assertEquals(1, repository.requests.size)

        clock.now = retryAt
        model.onAction(SearchAction.Submit)
        runCurrent()
        repository.complete(1, SearchOutcome.Found(emptyList(), incomplete = false))
        runCurrent()

        assertEquals(listOf("original", "different"), repository.requests.map { it.query })
        assertEquals(SearchStatus.Empty("different", incomplete = false), model.state.value.status)
    }

    private fun SearchViewModel.submit(query: String) {
        onAction(SearchAction.EditQuery(query))
        onAction(SearchAction.Submit)
    }

    private class ControlledSearch : RepositorySearch {
        val requests = mutableListOf<Request>()

        override suspend fun search(query: String): SearchOutcome = suspendCoroutine { continuation ->
            requests += Request(query, continuation)
        }

        fun complete(index: Int, outcome: SearchOutcome) {
            requests[index].continuation.resume(outcome)
        }

        data class Request(val query: String, val continuation: Continuation<SearchOutcome>)
    }

    private class MutableClock : Clock() {
        var now: Instant = Instant.parse("2026-11-15T17:00:00Z")

        override fun instant(): Instant = now
        override fun getZone(): ZoneId = ZoneOffset.UTC
        override fun withZone(zone: ZoneId): Clock = Clock.fixed(now, zone)
    }
}
