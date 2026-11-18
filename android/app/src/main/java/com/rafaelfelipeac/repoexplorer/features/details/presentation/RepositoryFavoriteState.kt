package com.rafaelfelipeac.repoexplorer.features.details.presentation

internal sealed interface RepositoryFavoriteState {
    data object Loading : RepositoryFavoriteState
    data object ReadFailed : RepositoryFavoriteState
    data class Ready(
        val saved: Boolean,
        val pending: Boolean,
        val failed: Boolean,
    ) : RepositoryFavoriteState
}
