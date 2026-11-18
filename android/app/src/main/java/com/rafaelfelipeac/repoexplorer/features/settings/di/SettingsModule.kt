package com.rafaelfelipeac.repoexplorer.features.settings.di

import com.rafaelfelipeac.repoexplorer.features.settings.data.DataStoreSettingsRepository
import com.rafaelfelipeac.repoexplorer.features.settings.data.settingsDataStore
import com.rafaelfelipeac.repoexplorer.features.settings.domain.SettingsRepository
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsViewModel
import org.koin.android.ext.koin.androidContext
import org.koin.core.module.dsl.viewModel
import org.koin.dsl.module

internal val settingsModule = module {
    single<SettingsRepository> { DataStoreSettingsRepository(androidContext().settingsDataStore) }
    viewModel { SettingsViewModel(get()) }
}
