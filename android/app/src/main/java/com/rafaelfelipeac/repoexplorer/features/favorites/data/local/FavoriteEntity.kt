package com.rafaelfelipeac.repoexplorer.features.favorites.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "favorites")
internal data class FavoriteEntity(
    @PrimaryKey val id: Long,
    val name: String,
    val owner: String,
    val description: String?,
    val language: String?,
    val stars: Long,
    val forks: Long,
    val gitHubUrl: String?,
    val updatedAt: String?,
    val savedAtMillis: Long,
)
