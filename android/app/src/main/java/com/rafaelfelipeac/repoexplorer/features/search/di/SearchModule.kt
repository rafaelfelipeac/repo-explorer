package com.rafaelfelipeac.repoexplorer.features.search.di

import com.rafaelfelipeac.repoexplorer.features.search.data.GitHubSearchRepository
import com.rafaelfelipeac.repoexplorer.features.search.data.githubSearchApi
import com.rafaelfelipeac.repoexplorer.features.search.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchViewModel
import java.util.concurrent.TimeUnit
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.OkHttpClient
import org.koin.core.module.dsl.viewModel
import org.koin.dsl.module

internal val searchModule = module {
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
