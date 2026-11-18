package com.rafaelfelipeac.repoexplorer.features.settings.presentation

import com.rafaelfelipeac.repoexplorer.core.model.AppTheme

internal sealed interface SettingsAction {
    data class SelectTheme(val theme: AppTheme) : SettingsAction
    data object RetryLoad : SettingsAction
}
