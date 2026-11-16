package com.rafaelfelipeac.repoexplorer.domain

import kotlinx.coroutines.flow.Flow

internal interface FavoritesRepository {
    fun observeFavorites(): Flow<List<RepositorySummary>>
    suspend fun save(repository: RepositorySummary)
    suspend fun remove(repositoryId: Long)
}
