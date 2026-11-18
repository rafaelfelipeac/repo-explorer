package com.rafaelfelipeac.repoexplorer.features.search.di

import com.rafaelfelipeac.repoexplorer.features.search.data.GitHubSearchApi
import com.rafaelfelipeac.repoexplorer.features.search.data.GitHubSearchRepository
import com.rafaelfelipeac.repoexplorer.features.search.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchViewModel
import org.koin.core.module.dsl.viewModel
import org.koin.dsl.module
import retrofit2.Retrofit

internal val searchModule = module {
    single { get<Retrofit>().create(GitHubSearchApi::class.java) }
    single<RepositorySearch> { GitHubSearchRepository(get()) }
    viewModel { SearchViewModel(get()) }
}
