package com.rafaelfelipeac.repoexplorer.features.favorites.presentation

import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.favorites.domain.FavoritesRepository
import java.io.IOException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.emitAll
import kotlinx.coroutines.flow.flow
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
class FavoritesViewModelTest {
    private val store = FakeFavorites()
    private val repository = RepositorySummary(1, "library", "sample", null, null, 3, 1, null, null)
    private lateinit var model: FavoritesViewModel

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
    fun waitsForTheDatabaseAndIgnoresDuplicateSaveActions() = runTest {
        model = FavoritesViewModel(store)
        runCurrent()
        assertEquals(FavoritesContent.Ready(emptyList()), model.state.value.content)

        model.onAction(FavoritesAction.SetSaved(repository, true))
        model.onAction(FavoritesAction.SetSaved(repository, true))
        runCurrent()

        assertEquals(listOf(repository.id), store.saves)
        assertEquals(FavoritesContent.Ready(emptyList()), model.state.value.content)
        assertTrue(repository.id in model.state.value.pendingIds)

        store.rows.value = listOf(repository)
        runCurrent()

        assertEquals(FavoritesContent.Ready(listOf(repository)), model.state.value.content)
        assertFalse(repository.id in model.state.value.pendingIds)
        model.onAction(FavoritesAction.SetSaved(repository, true))
        runCurrent()
        assertEquals(listOf(repository.id), store.saves)
    }

    @Test
    fun failedRemovalKeepsTheSavedSnapshotAndAllowsRetry() = runTest {
        store.rows.value = listOf(repository)
        store.failWrites = true
        model = FavoritesViewModel(store)
        runCurrent()

        model.onAction(FavoritesAction.SetSaved(repository, false))
        runCurrent()

        assertEquals(FavoritesContent.Ready(listOf(repository)), model.state.value.content)
        assertEquals(setOf(repository.id), model.state.value.failedIds)
        assertTrue(model.state.value.pendingIds.isEmpty())

        store.failWrites = false
        model.onAction(FavoritesAction.SetSaved(repository, false))
        runCurrent()
        store.rows.value = emptyList()
        runCurrent()

        assertEquals(listOf(repository.id, repository.id), store.removes)
        assertEquals(FavoritesContent.Ready(emptyList()), model.state.value.content)
        assertTrue(model.state.value.failedIds.isEmpty())
        assertTrue(model.state.value.pendingIds.isEmpty())
    }

    @Test
    fun canRetryAfterAReadFailure() = runTest {
        store.failReads = true
        model = FavoritesViewModel(store)
        runCurrent()
        assertEquals(FavoritesContent.ReadFailed, model.state.value.content)

        model.onAction(FavoritesAction.SetSaved(repository, true))
        runCurrent()
        assertTrue(store.saves.isEmpty())

        store.failReads = false
        store.rows.value = listOf(repository)
        model.onAction(FavoritesAction.RetryLoad)
        runCurrent()
        assertEquals(FavoritesContent.Ready(listOf(repository)), model.state.value.content)
    }

    private class FakeFavorites : FavoritesRepository {
        val rows = MutableStateFlow<List<RepositorySummary>>(emptyList())
        val saves = mutableListOf<Long>()
        val removes = mutableListOf<Long>()
        var failReads = false
        var failWrites = false

        override fun observeFavorites(): Flow<List<RepositorySummary>> = flow {
            if (failReads) throw IOException("read failed")
            emitAll(rows)
        }

        override suspend fun save(repository: RepositorySummary) {
            saves += repository.id
            if (failWrites) throw IOException("save failed")
        }

        override suspend fun remove(repositoryId: Long) {
            removes += repositoryId
            if (failWrites) throw IOException("remove failed")
        }
    }
}
