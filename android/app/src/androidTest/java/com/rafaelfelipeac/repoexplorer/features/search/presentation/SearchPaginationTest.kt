package com.rafaelfelipeac.repoexplorer.features.search.presentation

import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToNode
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesUiState
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsUiState
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class SearchPaginationTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun requestsMoreNearTheEndAndLetsTheUserRetryFromTheList() {
        val firstPage = (1L..30L).map(::repository)
        val results = SearchStatus.Results(SearchRequest("kotlin"), firstPage, false, SearchPagination.Available(2))
        val searchState = MutableStateFlow(SearchUiState(query = "kotlin", status = results))
        val favoritesState = MutableStateFlow(FavoritesUiState())
        val actions = mutableListOf<SearchAction>()
        val loading = rule.activity.getString(R.string.search_page_loading)
        val pageError = rule.activity.getString(R.string.search_page_error)
        val retry = rule.activity.getString(R.string.action_retry)
        val lastResult = repository(31)

        rule.setContent {
            MaterialTheme {
                RepoExplorerNavigation(
                    settingsState = MutableStateFlow(SettingsUiState(loading = false)),
                    onSettingsAction = {},
                    searchState = searchState,
                    createDetailsViewModel = { error("Unexpected navigation to Details") },
                    onSearchAction = { action ->
                        actions += action
                        val status = when (action) {
                            SearchAction.LoadNextPage -> results.copy(pagination = SearchPagination.Loading)
                            SearchAction.Retry -> results.copy(
                                repositories = firstPage + lastResult,
                                pagination = SearchPagination.End,
                            )
                            else -> error("Unexpected search action: $action")
                        }
                        searchState.value = searchState.value.copy(status = status)
                    },
                    favoritesState = favoritesState,
                    onFavoritesAction = {},
                    onOpenGitHub = { false },
                )
            }
        }

        rule.runOnIdle { assertEquals(emptyList<SearchAction>(), actions) }
        val list = rule.onNode(hasScrollAction())
        list.performScrollToNode(hasText(firstPage.last().name))
        list.performScrollToNode(hasText(loading))
        rule.onNodeWithText(loading).assertIsDisplayed()
        rule.runOnIdle {
            assertEquals(listOf(SearchAction.LoadNextPage), actions)
            searchState.value = searchState.value.copy(
                status = results.copy(pagination = SearchPagination.Error(2, RepositoryFailure.Http(403))),
            )
        }

        list.performScrollToNode(hasText(pageError))
        rule.onNodeWithText(pageError).assertIsDisplayed()
        list.performScrollToNode(hasText(retry))
        rule.onNodeWithText(retry).performClick()
        list.performScrollToNode(hasText(lastResult.name))
        rule.onNodeWithText(lastResult.name).assertIsDisplayed()
        rule.runOnIdle { assertEquals(listOf(SearchAction.LoadNextPage, SearchAction.Retry), actions) }
    }

    private fun repository(id: Long) =
        RepositorySummary(id, "repository-$id", "sample", null, "Kotlin", 0, 0, null, null)
}
