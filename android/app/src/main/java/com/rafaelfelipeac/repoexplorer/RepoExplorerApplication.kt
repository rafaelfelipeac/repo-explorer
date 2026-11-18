package com.rafaelfelipeac.repoexplorer

import android.app.Application
import com.rafaelfelipeac.repoexplorer.core.di.networkModule
import com.rafaelfelipeac.repoexplorer.features.details.di.detailsModule
import com.rafaelfelipeac.repoexplorer.features.favorites.di.favoritesModule
import com.rafaelfelipeac.repoexplorer.features.search.di.searchModule
import com.rafaelfelipeac.repoexplorer.features.settings.di.settingsModule
import org.koin.android.ext.koin.androidContext
import org.koin.core.context.startKoin

internal class RepoExplorerApplication : Application() {
    override fun onCreate() {
        super.onCreate()

        startKoin {
            androidContext(this@RepoExplorerApplication)
            modules(networkModule, searchModule, favoritesModule, detailsModule, settingsModule)
        }
    }
}
