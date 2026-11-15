package com.rafaelfelipeac.repoexplorer

import android.app.Application
import com.rafaelfelipeac.repoexplorer.data.GitHubSearchRepository
import com.rafaelfelipeac.repoexplorer.data.githubSearchApi
import com.rafaelfelipeac.repoexplorer.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.presentation.search.SearchViewModel
import java.util.concurrent.TimeUnit
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.OkHttpClient
import org.koin.android.ext.koin.androidContext
import org.koin.core.context.startKoin
import org.koin.core.module.dsl.viewModel
import org.koin.dsl.module

internal class RepoExplorerApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        startKoin {
            androidContext(this@RepoExplorerApplication)
            modules(searchModule)
        }
    }
}

private val searchModule = module {
    single {
        OkHttpClient.Builder()
            .callTimeout(20, TimeUnit.SECONDS)
            .retryOnConnectionFailure(false)
            .build()
    }
    single { githubSearchApi("https://api.github.com/".toHttpUrl(), get()) }
    single<RepositorySearch> { GitHubSearchRepository(get()) }
    viewModel { SearchViewModel(get()) }
}
