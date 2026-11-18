package com.rafaelfelipeac.repoexplorer.features.details.presentation

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary

internal sealed interface RepositoryDetailsUiState {
    data object Loading : RepositoryDetailsUiState
    data class Loaded(val repository: RepositorySummary, val offline: Boolean = false) : RepositoryDetailsUiState
    data class Error(val failure: RepositoryFailure) : RepositoryDetailsUiState
}
