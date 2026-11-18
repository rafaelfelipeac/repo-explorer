package com.rafaelfelipeac.repoexplorer.features.favorites.presentation

import android.content.Context
import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.lifecycle.viewModelScope
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.favorites.data.RoomFavoritesRepository
import com.rafaelfelipeac.repoexplorer.features.favorites.data.local.FavoritesDatabase
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchStatus
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchUiState
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class FavoritesFlowTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun savesInDetailsAndRemovesFromTheSameDetailsOpenedThroughFavorites() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val database = Room.inMemoryDatabaseBuilder(context, FavoritesDatabase::class.java).build()
        val model = FavoritesViewModel(RoomFavoritesRepository(database.favoritesDao()))
        val repository = RepositorySummary(
            id = 42,
            name = "fixture-library",
            owner = "sample",
            description = "A saved description.",
            language = "Kotlin",
            stars = 9,
            forks = 1,
            gitHubUrl = "https://github.com/sample/fixture-library",
            updatedAt = null,
        )
        val searchState = MutableStateFlow(
            SearchUiState(query = "fixture", status = SearchStatus.Results(SearchRequest("fixture"), listOf(repository), false)),
        )
        try {
            rule.setContent {
                MaterialTheme {
                    RepoExplorerNavigation(
                        searchState = searchState,
                        onSearchAction = { error("This test must work without a search request") },
                        favoritesState = model.state,
                        onFavoritesAction = model::onAction,
                        onOpenGitHub = { false },
                    )
                }
            }

            rule.onNodeWithText("Favorites").performClick()
            awaitText("No favorites yet. Add a repository from its details screen.")
            rule.onNodeWithText("Search repositories").performClick()
            rule.onNodeWithText(repository.name).performClick()
            awaitText("Add to favorites")
            rule.onNodeWithText("Add to favorites").performClick()
            awaitText("Remove from favorites")
            rule.onNodeWithText("Back").performClick()

            rule.onNodeWithText("Favorites").performClick()
            rule.onNodeWithText(repository.name).assertIsDisplayed().performClick()
            rule.onNodeWithText("A saved description.").assertIsDisplayed()
            rule.onNodeWithText("Remove from favorites").performClick()
            awaitText("Add to favorites")
            rule.onNodeWithText(repository.name).assertIsDisplayed()
            rule.onNodeWithText("Back").performClick()

            awaitText("No favorites yet. Add a repository from its details screen.")
        } finally {
            model.viewModelScope.cancel()
            database.close()
        }
    }

    private fun awaitText(text: String) {
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithText(text).fetchSemanticsNodes().isNotEmpty()
        }
    }
}
