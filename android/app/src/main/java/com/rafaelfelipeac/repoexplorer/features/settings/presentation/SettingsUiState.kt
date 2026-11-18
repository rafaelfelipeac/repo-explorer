package com.rafaelfelipeac.repoexplorer.features.settings.presentation

import com.rafaelfelipeac.repoexplorer.core.model.AppTheme

internal data class SettingsUiState(
    val theme: AppTheme = AppTheme.System,
    val loading: Boolean = true,
    val loadFailed: Boolean = false,
    val saving: Boolean = false,
    val saveFailed: Boolean = false,
)
