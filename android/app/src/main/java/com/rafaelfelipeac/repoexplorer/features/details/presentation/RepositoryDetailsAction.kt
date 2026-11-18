package com.rafaelfelipeac.repoexplorer.features.details.presentation

internal sealed interface RepositoryDetailsAction {
    data object Retry : RepositoryDetailsAction
}
