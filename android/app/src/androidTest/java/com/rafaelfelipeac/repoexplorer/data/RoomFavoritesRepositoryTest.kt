package com.rafaelfelipeac.repoexplorer.data

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.data.favorites.FavoritesDatabase
import com.rafaelfelipeac.repoexplorer.data.favorites.RoomFavoritesRepository
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import java.util.UUID
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class RoomFavoritesRepositoryTest {
    @Test
    fun snapshotsAndRemovalsSurviveReopeningTheDatabaseWithoutNetwork() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val databaseName = "favorites-test-${UUID.randomUUID()}.db"
        val first = RepositorySummary(
            id = 1,
            name = "library",
            owner = "sample",
            description = "Persisted description",
            language = "Kotlin",
            stars = 123,
            forks = 4,
            gitHubUrl = "https://github.com/sample/library",
            updatedAt = Instant.parse("2026-11-14T18:00:00Z"),
        )
        val second = RepositorySummary(2, "other", "sample", null, null, 0, 0, null, null)

        try {
            withDatabase(context, databaseName) { store ->
                store.save(first)
                store.save(first.copy(description = "Duplicate should keep the original"))
                store.save(second)
            }
            withDatabase(context, databaseName) { store ->
                assertEquals(listOf(second, first), store.observeFavorites().first())
                store.remove(first.id)
                store.remove(first.id)
            }
            withDatabase(context, databaseName) { store ->
                assertEquals(listOf(second), store.observeFavorites().first())
            }
        } finally {
            context.deleteDatabase(databaseName)
        }
        Unit
    }

    private suspend fun withDatabase(
        context: Context,
        name: String,
        block: suspend (RoomFavoritesRepository) -> Unit,
    ) {
        val database = Room.databaseBuilder(context, FavoritesDatabase::class.java, name).build()
        val clock = Clock.fixed(Instant.parse("2026-11-15T21:00:00Z"), ZoneOffset.UTC)
        try {
            block(RoomFavoritesRepository(database.favoritesDao(), clock))
        } finally {
            database.close()
        }
    }
}
