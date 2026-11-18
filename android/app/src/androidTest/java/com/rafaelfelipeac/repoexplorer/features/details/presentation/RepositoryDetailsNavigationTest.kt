package com.rafaelfelipeac.repoexplorer.features.details.presentation

import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToNode
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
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
import java.time.Instant
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.flowOf
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class RepositoryDetailsNavigationTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun opensTheSelectedRepositoryAndRestoresItsListPositionOnSystemBack() {
        val repositories = (1L..30L).map(::repository)
        val selected = repositories[23]
        var openedUrl: String? = null
        showResults(repositories) { url ->
            openedUrl = url
            true
        }

        rule.onNode(hasScrollAction()).performScrollToNode(hasText(selected.name))
        val result = rule.onNodeWithText(selected.name).assertIsDisplayed()
        val originalTop = result.fetchSemanticsNode().boundsInRoot.top
        result.performClick()

        rule.onNodeWithText(selected.name).assertIsDisplayed()
        rule.onNodeWithText("Owner: sample").assertIsDisplayed()
        rule.onNodeWithText("Fresh details for repository-24").assertIsDisplayed()
        rule.onNodeWithText("Language: Kotlin").assertIsDisplayed()
        rule.onNodeWithText("Stars: 24").assertIsDisplayed()
        rule.onNodeWithText("Forks: 48").assertIsDisplayed()
        rule.onNodeWithText("Updated:", substring = true).assertIsDisplayed()
        rule.onNodeWithText(requireNotNull(selected.gitHubUrl)).assertIsDisplayed()
        rule.onNodeWithText("Open on GitHub").performClick()
        rule.runOnIdle { assertEquals(selected.gitHubUrl, openedUrl) }

        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }

        val restoredTop = result.assertIsDisplayed().fetchSemanticsNode().boundsInRoot.top
        assertEquals(originalTop, restoredTop, 0.5f)
        rule.onNodeWithText("Open on GitHub").assertDoesNotExist()
        rule.onNode(hasScrollAction()).performScrollToNode(hasText("kotlin"))
        rule.onNodeWithText("kotlin").assertIsDisplayed()
    }

    @Test
    fun displaysSafeFeedbackForAnUnavailableLinkAndSupportsOnScreenBack() {
        val selected = repository(1).copy(description = null, language = null, gitHubUrl = null, updatedAt = null)
        showResults(listOf(selected))

        rule.onNodeWithText(selected.name).performClick()

        rule.onNodeWithText("A valid GitHub link isn’t available for this repository.").assertIsDisplayed()
        rule.onNodeWithText("Open on GitHub").assertDoesNotExist()
        rule.onNodeWithContentDescription("Back").performClick()

        rule.onNodeWithText("Results for “kotlin”").assertIsDisplayed()
        rule.onNodeWithText(selected.name).assertIsDisplayed()
    }

    @Test
    fun keepsTheLinkVisibleWhenAndroidCannotOpenIt() {
        val selected = repository(1)
        showResults(listOf(selected)) { false }
        rule.onNodeWithText(selected.name).performClick()
        rule.onNodeWithText("Open on GitHub").performClick()

        rule.onNodeWithText("Couldn’t open GitHub.", substring = true).assertIsDisplayed()
        rule.onNodeWithText(requireNotNull(selected.gitHubUrl)).assertIsDisplayed()
    }

    private fun showResults(
        repositories: List<RepositorySummary>,
        openGitHub: (String) -> Boolean = { error("Unexpected external link: $it") },
    ) {
        val searchState = MutableStateFlow(
            SearchUiState(query = "kotlin", status = SearchStatus.Results(SearchRequest("kotlin"), repositories, incomplete = false)),
        )
        val favoritesState = MutableStateFlow(FavoritesUiState(content = FavoritesContent.Ready(emptyList())))
        rule.setContent {
            MaterialTheme {
                RepoExplorerNavigation(
                    settingsState = MutableStateFlow(SettingsUiState(loading = false)),
                    onSettingsAction = {},
                    searchState = searchState,
                    createDetailsViewModel = { id ->
                        RepositoryDetailsViewModel(
                            repositoryId = id,
                            details = RepositoryDetails { requestedId ->
                                assertEquals(id, requestedId)
                                val found = repositories.single { it.id == requestedId }
                                RepositoryDetailsOutcome.Found(
                                    found.copy(description = found.description?.let { "Fresh details for " + found.name }),
                                )
                            },
                            favorites = object : FavoritesRepository {
                                override fun observeFavorites() = flowOf(emptyList<RepositorySummary>())
                                override suspend fun save(repository: RepositorySummary) = error("Unexpected save")
                                override suspend fun remove(repositoryId: Long) = error("Unexpected removal")
                            },
                        )
                    },
                    onSearchAction = {},
                    favoritesState = favoritesState,
                    onFavoritesAction = {},
                    onOpenGitHub = openGitHub,
                )
            }
        }
    }

    private fun repository(id: Long) = RepositorySummary(
        id = id,
        name = "repository-$id",
        owner = "sample",
        description = "Description of repository-$id",
        language = "Kotlin",
        stars = id,
        forks = id * 2,
        gitHubUrl = "https://github.com/sample/repository-$id",
        updatedAt = Instant.parse("2026-11-14T18:00:00Z"),
    )
}
