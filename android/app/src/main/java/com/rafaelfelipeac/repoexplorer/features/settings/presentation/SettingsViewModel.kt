package com.rafaelfelipeac.repoexplorer.features.settings.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.core.model.AppTheme
import com.rafaelfelipeac.repoexplorer.features.settings.domain.SettingsRepository
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

internal class SettingsViewModel(private val repository: SettingsRepository) : ViewModel() {
    private val mutableState = MutableStateFlow(SettingsUiState())
    val state = mutableState.asStateFlow()

    init {
        observeTheme()
    }

    fun onAction(action: SettingsAction) {
        when (action) {
            is SettingsAction.SelectTheme -> saveTheme(action.theme)
            SettingsAction.RetryLoad -> if (state.value.loadFailed) observeTheme()
        }
    }

    private fun observeTheme() {
        mutableState.update { it.copy(loading = true, loadFailed = false) }
        viewModelScope.launch {
            try {
                repository.observeTheme().collect { theme ->
                    mutableState.update { it.copy(theme = theme, loading = false, loadFailed = false) }
                }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                mutableState.update { it.copy(loading = false, loadFailed = true) }
            }
        }
    }

    private fun saveTheme(theme: AppTheme) {
        val current = state.value
        if (current.loading || current.loadFailed || current.saving || theme == current.theme) return

        mutableState.update { it.copy(saving = true, saveFailed = false) }
        viewModelScope.launch {
            try {
                repository.setTheme(theme)
                state.first { it.theme == theme || it.loadFailed }
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: Exception) {
                mutableState.update { it.copy(saveFailed = true) }
            } finally {
                mutableState.update { it.copy(saving = false) }
            }
        }
    }
}
