package com.rafaelfelipeac.repoexplorer.features.favorites.presentation

import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary

internal data class FavoritesUiState(
    val content: FavoritesContent = FavoritesContent.Loading,
    val pendingIds: Set<Long> = emptySet(),
    val failedIds: Set<Long> = emptySet(),
    val selected: RepositorySummary? = null,
)

internal sealed interface FavoritesContent {
    data object Loading : FavoritesContent
    data object ReadFailed : FavoritesContent
    data class Ready(val repositories: List<RepositorySummary>) : FavoritesContent {
        fun contains(id: Long): Boolean = repositories.any { it.id == id }
    }
}
