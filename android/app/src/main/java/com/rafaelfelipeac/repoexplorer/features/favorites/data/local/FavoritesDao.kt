package com.rafaelfelipeac.repoexplorer.features.favorites.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import kotlinx.coroutines.flow.Flow

@Dao
internal interface FavoritesDao {
    @Query("SELECT * FROM favorites ORDER BY savedAtMillis DESC, id DESC")
    fun observeFavorites(): Flow<List<FavoriteEntity>>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insert(favorite: FavoriteEntity)

    @Query("DELETE FROM favorites WHERE id = :repositoryId")
    suspend fun remove(repositoryId: Long)
}
