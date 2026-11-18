package com.rafaelfelipeac.repoexplorer.features.details.presentation

import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetails
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetailsOutcome
import com.rafaelfelipeac.repoexplorer.features.favorites.domain.FavoritesRepository
import java.time.Clock
import java.time.Instant
import java.time.ZoneId
import java.time.ZoneOffset
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class RepositoryDetailsViewModelTest {
    private val remote = ControlledDetails()
    private val saved = FakeFavorites()
    private val clock = MutableClock()
    private val repository = RepositorySummary(42, "library", "sample", "Fresh", null, 4, 2, null, null)
    private lateinit var model: RepositoryDetailsViewModel

    @Before
    fun setUp() {
        Dispatchers.setMain(StandardTestDispatcher())
    }

    @After
    fun tearDown() {
        if (::model.isInitialized) model.viewModelScope.cancel()
        Dispatchers.resetMain()
    }

    @Test
    fun loadsByIdAndIgnoresRetryWhileLoading() = runTest {
        model = RepositoryDetailsViewModel(42, remote, saved, clock)
        assertEquals(RepositoryDetailsUiState.Loading, model.state.value)
        model.onAction(RepositoryDetailsAction.Retry)
        runCurrent()
        assertEquals(listOf(42L), remote.ids)
        remote.complete(0, RepositoryDetailsOutcome.Found(repository))
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Loaded(repository), model.state.value)
    }

    @Test
    fun retriesAFailedRequestAndPublishesTheFetchedMetadata() = runTest {
        model = RepositoryDetailsViewModel(42, remote, saved, clock)
        runCurrent()
        remote.complete(0, RepositoryDetailsOutcome.Failed(RepositoryFailure.Connectivity))
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Error(RepositoryFailure.Connectivity), model.state.value)
        model.onAction(RepositoryDetailsAction.Retry)
        runCurrent()
        assertEquals(listOf(42L, 42L), remote.ids)
        remote.complete(1, RepositoryDetailsOutcome.Found(repository))
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Loaded(repository), model.state.value)
    }

    @Test
    fun attemptsGitHubBeforeShowingAnOfflineSnapshotAndRefreshesOnRetry() = runTest {
        val snapshot = repository.copy(description = "Saved earlier")
        saved.rows.value = listOf(snapshot)
        model = RepositoryDetailsViewModel(42, remote, saved, clock)
        runCurrent()
        assertEquals(listOf(42L), remote.ids)
        assertEquals(RepositoryDetailsUiState.Loading, model.state.value)
        remote.complete(0, RepositoryDetailsOutcome.Failed(RepositoryFailure.Timeout))
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Loaded(snapshot, offline = true), model.state.value)
        model.onAction(RepositoryDetailsAction.Retry)
        runCurrent()
        remote.complete(1, RepositoryDetailsOutcome.Found(repository))
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Loaded(repository), model.state.value)
        assertEquals(listOf(snapshot), saved.rows.value)
    }

    @Test
    fun showsNotFoundEvenWhenASavedSnapshotExists() = runTest {
        saved.rows.value = listOf(repository)
        model = RepositoryDetailsViewModel(42, remote, saved, clock)
        runCurrent()
        remote.complete(0, RepositoryDetailsOutcome.Failed(RepositoryFailure.Http(404)))
        runCurrent()
        model.onAction(RepositoryDetailsAction.Retry)
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Error(RepositoryFailure.Http(404)), model.state.value)
        assertEquals(listOf(42L), remote.ids)
    }

    @Test
    fun respectsTheServerResetTimeBeforeRetrying() = runTest {
        model = RepositoryDetailsViewModel(42, remote, saved, clock)
        runCurrent()
        val reset = clock.now.plusSeconds(90)
        remote.complete(0, RepositoryDetailsOutcome.Failed(RepositoryFailure.RateLimited(reset)))
        runCurrent()
        model.onAction(RepositoryDetailsAction.Retry)
        runCurrent()
        assertEquals(1, remote.ids.size)
        clock.now = reset
        model.onAction(RepositoryDetailsAction.Retry)
        runCurrent()
        remote.complete(1, RepositoryDetailsOutcome.Found(repository))
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Loaded(repository), model.state.value)
    }

    @Test
    fun cancelledDestinationRejectsALateResponse() = runTest {
        model = RepositoryDetailsViewModel(42, remote, saved, clock)
        runCurrent()
        model.viewModelScope.cancel()
        remote.complete(0, RepositoryDetailsOutcome.Found(repository))
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Loading, model.state.value)
    }

    @Test
    fun invalidIdsFailWithoutSendingARequest() = runTest {
        model = RepositoryDetailsViewModel(-1, remote, saved, clock)
        runCurrent()
        assertEquals(RepositoryDetailsUiState.Error(RepositoryFailure.Http(404)), model.state.value)
        assertTrue(remote.ids.isEmpty())
    }

    private class ControlledDetails : RepositoryDetails {
        val ids = mutableListOf<Long>()
        private val continuations = mutableListOf<Continuation<RepositoryDetailsOutcome>>()

        override suspend fun load(repositoryId: Long): RepositoryDetailsOutcome = suspendCoroutine {
            ids += repositoryId
            continuations += it
        }

        fun complete(index: Int, outcome: RepositoryDetailsOutcome) {
            continuations[index].resume(outcome)
        }
    }

    private class FakeFavorites : FavoritesRepository {
        val rows = MutableStateFlow<List<RepositorySummary>>(emptyList())
        override fun observeFavorites() = rows
        override suspend fun save(repository: RepositorySummary) = error("Unexpected save")
        override suspend fun remove(repositoryId: Long) = error("Unexpected remove")
    }

    private class MutableClock : Clock() {
        var now: Instant = Instant.parse("2026-11-18T12:00:00Z")
        override fun instant(): Instant = now
        override fun getZone(): ZoneId = ZoneOffset.UTC
        override fun withZone(zone: ZoneId): Clock = Clock.fixed(now, zone)
    }
}
