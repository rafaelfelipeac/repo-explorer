package com.rafaelfelipeac.repoexplorer.features.favorites.domain

import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import kotlinx.coroutines.flow.Flow

internal interface FavoritesRepository {
    fun observeFavorites(): Flow<List<RepositorySummary>>
    suspend fun save(repository: RepositorySummary)
    suspend fun remove(repositoryId: Long)
}
