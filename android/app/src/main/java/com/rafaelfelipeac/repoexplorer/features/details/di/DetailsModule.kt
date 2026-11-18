package com.rafaelfelipeac.repoexplorer.features.details.di

import com.rafaelfelipeac.repoexplorer.features.details.data.GitHubDetailsApi
import com.rafaelfelipeac.repoexplorer.features.details.data.GitHubRepositoryDetails
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetails
import com.rafaelfelipeac.repoexplorer.features.details.presentation.RepositoryDetailsViewModel
import org.koin.core.module.dsl.viewModel
import org.koin.dsl.module
import retrofit2.Retrofit

internal val detailsModule = module {
    single { get<Retrofit>().create(GitHubDetailsApi::class.java) }
    single<RepositoryDetails> { GitHubRepositoryDetails(get()) }
    viewModel { (repositoryId: Long) -> RepositoryDetailsViewModel(repositoryId, get(), get()) }
}
