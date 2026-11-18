package com.rafaelfelipeac.repoexplorer.features.details.domain

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary

internal fun interface RepositoryDetails {
    suspend fun load(repositoryId: Long): RepositoryDetailsOutcome
}

internal sealed interface RepositoryDetailsOutcome {
    data class Found(val repository: RepositorySummary) : RepositoryDetailsOutcome
    data class Failed(val failure: RepositoryFailure) : RepositoryDetailsOutcome
}
