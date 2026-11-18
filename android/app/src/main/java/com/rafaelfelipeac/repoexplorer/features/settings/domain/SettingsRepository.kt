package com.rafaelfelipeac.repoexplorer.features.settings.domain

import com.rafaelfelipeac.repoexplorer.core.model.AppTheme
import kotlinx.coroutines.flow.Flow

internal interface SettingsRepository {
    fun observeTheme(): Flow<AppTheme>
    suspend fun setTheme(theme: AppTheme)
}
