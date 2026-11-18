package com.rafaelfelipeac.repoexplorer.features.favorites.presentation

import android.content.Context
import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.lifecycle.viewModelScope
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetails
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetailsOutcome
import com.rafaelfelipeac.repoexplorer.features.details.presentation.RepositoryDetailsViewModel
import com.rafaelfelipeac.repoexplorer.features.favorites.data.RoomFavoritesRepository
import com.rafaelfelipeac.repoexplorer.features.favorites.data.local.FavoritesDatabase
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchStatus
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchUiState
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsUiState
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class FavoritesFlowTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun savesInDetailsAndRemovesFromTheSameDetailsOpenedThroughFavorites() {
        withFavorites { repository, _ ->
            rule.onNodeWithText("Favorites").performClick()
            awaitText("No favorites yet. Tap a repository’s star to save it.")
            rule.onNodeWithText("Search repositories").performClick()
            rule.onNodeWithText(repository.name).performClick()
            awaitDescription("Add sample/fixture-library to favorites")
            rule.onNodeWithContentDescription("Add sample/fixture-library to favorites").performClick()
            awaitDescription("Remove sample/fixture-library from favorites")
            rule.onNodeWithContentDescription("Back").performClick()

            rule.onNodeWithText("Favorites").performClick()
            rule.onNodeWithText(repository.name).assertIsDisplayed().performClick()
            rule.onNodeWithText("A saved description.").assertIsDisplayed()
            rule.onNodeWithContentDescription("Remove sample/fixture-library from favorites").performClick()
            awaitDescription("Add sample/fixture-library to favorites")
            rule.onNodeWithText(repository.name).assertIsDisplayed()
            rule.onNodeWithContentDescription("Back").performClick()

            awaitText("No favorites yet. Tap a repository’s star to save it.")
        }
    }

    @Test
    fun savesFromSearchAndRemovesFromFavoritesWithoutEnteringDetails() {
        withFavorites { repository, model ->
            val add = "Add sample/fixture-library to favorites"
            val remove = "Remove sample/fixture-library from favorites"
            awaitDescription(add)
            rule.onNodeWithContentDescription(add).assertIsOff().performClick()
            awaitDescription(remove)
            rule.onNodeWithContentDescription(remove).assertIsOn()
            rule.onNodeWithText("Results for “fixture”").assertIsDisplayed()
            rule.onNodeWithContentDescription("Back").assertDoesNotExist()

            rule.onNodeWithText("Favorites").performClick()
            rule.onNodeWithText(repository.name).assertIsDisplayed()
            rule.onNodeWithContentDescription(remove).assertIsOn().performClick()
            awaitText("No favorites yet. Tap a repository’s star to save it.")
            rule.onNodeWithContentDescription("Back").assertDoesNotExist()

            rule.onNodeWithText("Search repositories").performClick()
            rule.onNodeWithContentDescription(add).assertIsOff()
            rule.runOnIdle {
                org.junit.Assert.assertTrue(
                    (model.state.value.content as FavoritesContent.Ready).repositories.isEmpty(),
                )
            }
        }
    }

    private fun withFavorites(check: (RepositorySummary, FavoritesViewModel) -> Unit) {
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
                        settingsState = MutableStateFlow(SettingsUiState(loading = false)),
                        onSettingsAction = {},
                        searchState = searchState,
                        createDetailsViewModel = { id ->
                            RepositoryDetailsViewModel(
                                id,
                                RepositoryDetails { requestedId ->
                                    assertEquals(repository.id, requestedId)
                                    RepositoryDetailsOutcome.Found(repository)
                                },
                                RoomFavoritesRepository(database.favoritesDao()),
                            )
                        },
                        onSearchAction = { error("This test must work without a search request") },
                        favoritesState = model.state,
                        onFavoritesAction = model::onAction,
                        onOpenGitHub = { false },
                    )
                }
            }

            check(repository, model)
        } finally {
            model.viewModelScope.cancel()
            database.close()
        }
    }

    private fun awaitDescription(description: String) {
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithContentDescription(description).fetchSemanticsNodes().isNotEmpty()
        }
    }

    private fun awaitText(text: String) {
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithText(text).fetchSemanticsNodes().isNotEmpty()
        }
    }
}
