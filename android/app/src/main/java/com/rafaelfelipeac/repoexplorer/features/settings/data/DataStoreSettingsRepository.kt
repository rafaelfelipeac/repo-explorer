package com.rafaelfelipeac.repoexplorer.features.settings.data

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.rafaelfelipeac.repoexplorer.core.model.AppTheme
import com.rafaelfelipeac.repoexplorer.features.settings.domain.SettingsRepository
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map

internal val Context.settingsDataStore: DataStore<Preferences> by preferencesDataStore(name = "settings")

internal class DataStoreSettingsRepository(private val store: DataStore<Preferences>) : SettingsRepository {
    override fun observeTheme(): Flow<AppTheme> = store.data.map { preferences ->
        val saved = preferences[ThemeKey]
        AppTheme.entries.firstOrNull { it.name == saved } ?: AppTheme.System
    }.distinctUntilChanged()

    override suspend fun setTheme(theme: AppTheme) {
        store.edit { preferences -> preferences[ThemeKey] = theme.name }
    }

    private companion object {
        val ThemeKey = stringPreferencesKey("theme")
    }
}
