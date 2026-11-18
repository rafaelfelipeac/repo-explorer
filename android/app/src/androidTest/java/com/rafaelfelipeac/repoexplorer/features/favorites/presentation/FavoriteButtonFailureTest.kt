package com.rafaelfelipeac.repoexplorer.features.favorites.presentation

import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.lifecycle.viewModelScope
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.favorites.domain.FavoritesRepository
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchStatus
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchUiState
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsUiState
import java.io.IOException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class FavoriteButtonFailureTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun disablesTheStarDuringWritesAndAllowsRetryWithoutChangingItsCommittedState() {
        val repository = RepositorySummary(1, "library", "sample", null, null, 3, 1, null, null)
        val store = ControlledFavorites()
        val model = FavoritesViewModel(store)
        val searchState = MutableStateFlow(
            SearchUiState(status = SearchStatus.Results(SearchRequest("library"), listOf(repository), false)),
        )
        try {
            rule.setContent {
                MaterialTheme {
                    RepoExplorerNavigation(
                        settingsState = MutableStateFlow(SettingsUiState(loading = false)),
                        onSettingsAction = {},
                        searchState = searchState,
                    createDetailsViewModel = { error("Unexpected navigation to Details") },
                        onSearchAction = {},
                        favoritesState = model.state,
                        onFavoritesAction = model::onAction,
                        onOpenGitHub = { false },
                    )
                }
            }

            val add = "Add sample/library to favorites"
            val remove = "Remove sample/library from favorites"
            awaitDescription(add)
            rule.onNodeWithContentDescription(add).performClick()
            awaitDescription("Updating favorites…")
            rule.onNodeWithContentDescription("Updating favorites…").assertIsNotEnabled().assertIsOff()
            rule.runOnIdle {
                assertEquals(1, store.saves)
                store.write.completeExceptionally(IOException("save failed"))
            }
            awaitText("Couldn’t update favorites. Try again.")
            rule.onNodeWithContentDescription(add).assertIsOff().assertIsEnabled()

            rule.runOnIdle { store.write = CompletableDeferred() }
            rule.onNodeWithContentDescription(add).performClick()
            awaitDescription("Updating favorites…")
            rule.runOnIdle { store.write.complete(Unit) }
            awaitDescription(remove)
            rule.onNodeWithContentDescription(remove).assertIsOn()
            rule.onNodeWithText("Couldn’t update favorites. Try again.").assertDoesNotExist()

            rule.onNodeWithText("Favorites").performClick()
            rule.onNodeWithContentDescription(remove).performClick()
            awaitDescription("Updating favorites…")
            rule.onNodeWithContentDescription("Updating favorites…").assertIsNotEnabled().assertIsOn()
            rule.runOnIdle { store.removal.completeExceptionally(IOException("remove failed")) }
            awaitText("Couldn’t update favorites. Try again.")
            rule.onNodeWithText(repository.name).assertIsDisplayed()
            rule.onNodeWithContentDescription(remove).assertIsOn().assertIsEnabled()
        } finally {
            model.viewModelScope.cancel()
        }
    }

    private fun awaitDescription(text: String) {
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithContentDescription(text).fetchSemanticsNodes().isNotEmpty()
        }
    }

    private fun awaitText(text: String) {
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithText(text).fetchSemanticsNodes().isNotEmpty()
        }
    }

    private class ControlledFavorites : FavoritesRepository {
        val rows = MutableStateFlow<List<RepositorySummary>>(emptyList())
        var write = CompletableDeferred<Unit>()
        val removal = CompletableDeferred<Unit>()
        var saves = 0

        override fun observeFavorites() = rows

        override suspend fun save(repository: RepositorySummary) {
            saves += 1
            write.await()
            rows.value = listOf(repository)
        }

        override suspend fun remove(repositoryId: Long) {
            removal.await()
            rows.value = rows.value.filterNot { it.id == repositoryId }
        }
    }
}
