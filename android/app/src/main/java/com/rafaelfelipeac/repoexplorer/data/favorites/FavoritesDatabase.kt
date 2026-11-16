package com.rafaelfelipeac.repoexplorer.data.favorites

import androidx.room.Dao
import androidx.room.Database
import androidx.room.Entity
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.PrimaryKey
import androidx.room.Query
import androidx.room.RoomDatabase
import kotlinx.coroutines.flow.Flow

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

@Dao
internal interface FavoritesDao {
    @Query("SELECT * FROM favorites ORDER BY savedAtMillis DESC, id DESC")
    fun observeFavorites(): Flow<List<FavoriteEntity>>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insert(favorite: FavoriteEntity)

    @Query("DELETE FROM favorites WHERE id = :repositoryId")
    suspend fun remove(repositoryId: Long)
}

@Database(entities = [FavoriteEntity::class], version = 1)
internal abstract class FavoritesDatabase : RoomDatabase() {
    abstract fun favoritesDao(): FavoritesDao
}
