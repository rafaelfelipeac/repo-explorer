package com.rafaelfelipeac.repoexplorer.features.details.presentation

import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetails
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetailsOutcome
import com.rafaelfelipeac.repoexplorer.features.favorites.domain.FavoritesRepository
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesContent
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesUiState
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchStatus
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchUiState
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsUiState
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class RepositoryDetailsLoadingTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private val snapshot = RepositorySummary(42, "library", "sample", "Search snapshot", "Kotlin", 1, 0, null, null)
    private val remote = ControlledDetails()

    @Test
    fun loadsByIdThenRetriesAnErrorAndRendersFreshDetails() {
        showApp()
        rule.onNodeWithText(snapshot.name).performClick()
        rule.onNodeWithText("Loading repository details…").assertIsDisplayed()
        rule.onNodeWithText("Search snapshot").assertDoesNotExist()
        rule.runOnIdle {
            assertEquals(listOf(42L), remote.ids)
            remote.responses[0].complete(RepositoryDetailsOutcome.Failed(RepositoryFailure.Connectivity))
        }
        awaitText("Couldn’t load repository details.")
        rule.onNodeWithText("Retry").performClick()
        awaitText("Loading repository details…")
        rule.runOnIdle {
            assertEquals(listOf(42L, 42L), remote.ids)
            remote.responses[1].complete(
                RepositoryDetailsOutcome.Found(snapshot.copy(description = "Fetched from Details API", stars = 99)),
            )
        }
        awaitText("Fetched from Details API")
        rule.onNodeWithText("Stars: 99").assertIsDisplayed()
        rule.onNodeWithText("Search snapshot").assertDoesNotExist()
    }

    @Test
    fun anOfflineFavoriteOpensUsingItsSavedMetadataAfterTheRequestFails() {
        showApp(saved = listOf(snapshot))
        rule.onNodeWithText("Favorites").performClick()
        rule.onNodeWithText(snapshot.name).performClick()
        rule.onNodeWithText("Loading repository details…").assertIsDisplayed()
        rule.runOnIdle {
            assertEquals(listOf(42L), remote.ids)
            remote.responses[0].complete(RepositoryDetailsOutcome.Failed(RepositoryFailure.Connectivity))
        }
        awaitText("Showing your saved copy. GitHub couldn’t be reached.")
        rule.onNodeWithText(snapshot.description!!).assertIsDisplayed()
        rule.onNodeWithText("Retry").assertIsDisplayed()
    }

    private fun showApp(saved: List<RepositorySummary> = emptyList()) {
        val favorites = object : FavoritesRepository {
            override fun observeFavorites() = MutableStateFlow(saved)
            override suspend fun save(repository: RepositorySummary) = error("Unexpected save")
            override suspend fun remove(repositoryId: Long) = error("Unexpected removal")
        }
        val search = MutableStateFlow(
            SearchUiState(status = SearchStatus.Results(SearchRequest("library"), listOf(snapshot), incomplete = false)),
        )
        val favoriteState = MutableStateFlow(FavoritesUiState(content = FavoritesContent.Ready(saved)))
        rule.setContent {
            MaterialTheme {
                RepoExplorerNavigation(
                    settingsState = MutableStateFlow(SettingsUiState(loading = false)),
                    onSettingsAction = {},
                    searchState = search,
                    onSearchAction = {},
                    favoritesState = favoriteState,
                    onFavoritesAction = {},
                    onOpenGitHub = { false },
                    createDetailsViewModel = { id -> RepositoryDetailsViewModel(id, remote, favorites) },
                )
            }
        }
    }

    private fun awaitText(text: String) {
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithText(text).fetchSemanticsNodes().isNotEmpty()
        }
    }

    private class ControlledDetails : RepositoryDetails {
        val ids = mutableListOf<Long>()
        val responses = mutableListOf<CompletableDeferred<RepositoryDetailsOutcome>>()

        override suspend fun load(repositoryId: Long): RepositoryDetailsOutcome {
            ids += repositoryId
            val response = CompletableDeferred<RepositoryDetailsOutcome>()
            responses += response
            return response.await()
        }
    }
}
