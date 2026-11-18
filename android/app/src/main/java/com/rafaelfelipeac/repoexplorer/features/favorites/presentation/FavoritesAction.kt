package com.rafaelfelipeac.repoexplorer.features.favorites.presentation

import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary

internal sealed interface FavoritesAction {
    data object RetryLoad : FavoritesAction
    data class Select(val repository: RepositorySummary) : FavoritesAction
    data class SetSaved(val repository: RepositorySummary, val saved: Boolean) : FavoritesAction
}
