package com.rafaelfelipeac.repoexplorer.features.settings.presentation

import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.core.model.AppTheme
import com.rafaelfelipeac.repoexplorer.features.settings.domain.SettingsRepository
import java.io.IOException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.cancel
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
class SettingsViewModelTest {
    private val store = FakeSettings()
    private lateinit var model: SettingsViewModel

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
    fun loadsThePersistedChoice() = runTest {
        store.theme.value = AppTheme.Dark
        model = SettingsViewModel(store)
        assertTrue(model.state.value.loading)
        runCurrent()
        assertEquals(SettingsUiState(theme = AppTheme.Dark, loading = false), model.state.value)
    }

    @Test
    fun waitsForPersistedStateAndIgnoresDuplicateSelectionsDuringSave() = runTest {
        model = SettingsViewModel(store)
        runCurrent()
        model.onAction(SettingsAction.SelectTheme(AppTheme.System))
        model.onAction(SettingsAction.SelectTheme(AppTheme.Dark))
        model.onAction(SettingsAction.SelectTheme(AppTheme.Light))
        runCurrent()
        assertEquals(listOf(AppTheme.Dark), store.writes)
        assertEquals(AppTheme.System, model.state.value.theme)
        assertTrue(model.state.value.saving)
        store.theme.value = AppTheme.Dark
        runCurrent()
        assertEquals(AppTheme.Dark, model.state.value.theme)
        assertFalse(model.state.value.saving)
    }

    @Test
    fun failedWriteKeepsTheCurrentThemeAndAllowsRetry() = runTest {
        store.failWrites = true
        model = SettingsViewModel(store)
        runCurrent()
        model.onAction(SettingsAction.SelectTheme(AppTheme.Light))
        runCurrent()
        assertTrue(model.state.value.saveFailed)
        assertFalse(model.state.value.saving)
        assertEquals(AppTheme.System, model.state.value.theme)
        store.failWrites = false
        model.onAction(SettingsAction.SelectTheme(AppTheme.Light))
        runCurrent()
        store.theme.value = AppTheme.Light
        runCurrent()
        assertEquals(listOf(AppTheme.Light, AppTheme.Light), store.writes)
        assertEquals(AppTheme.Light, model.state.value.theme)
        assertFalse(model.state.value.saveFailed)
    }

    @Test
    fun failedReadCanBeRetriedAndPreventsWritingAnUnknownState() = runTest {
        store.failReads = true
        model = SettingsViewModel(store)
        runCurrent()
        model.onAction(SettingsAction.SelectTheme(AppTheme.Dark))
        runCurrent()
        assertTrue(model.state.value.loadFailed)
        assertTrue(store.writes.isEmpty())
        store.failReads = false
        store.theme.value = AppTheme.Light
        model.onAction(SettingsAction.RetryLoad)
        runCurrent()
        assertEquals(SettingsUiState(theme = AppTheme.Light, loading = false), model.state.value)
    }

    private class FakeSettings : SettingsRepository {
        val theme = MutableStateFlow(AppTheme.System)
        val writes = mutableListOf<AppTheme>()
        var failReads = false
        var failWrites = false

        override fun observeTheme() = flow {
            if (failReads) throw IOException("read failed")
            emitAll(theme)
        }

        override suspend fun setTheme(theme: AppTheme) {
            writes += theme
            if (failWrites) throw IOException("write failed")
        }
    }
}
