package com.rafaelfelipeac.repoexplorer.features.search.presentation

import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesUiState
import com.rafaelfelipeac.repoexplorer.features.search.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchLanguage
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOptions
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOutcome
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchSort
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsUiState
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class SearchOptionsTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    @Test
    fun changesSortAndAppliesOrClearsTheLanguageFilterThroughSearch() {
        val repository = RecordingSearchRepository()
        val viewModel = SearchViewModel(repository)
        val favoritesState = MutableStateFlow(FavoritesUiState())
        rule.setContent {
            MaterialTheme {
                RepoExplorerNavigation(
                    settingsState = MutableStateFlow(SettingsUiState(loading = false)),
                    onSettingsAction = {},
                    searchState = viewModel.state,
                    createDetailsViewModel = { error("Unexpected navigation to Details") },
                    onSearchAction = viewModel::onAction,
                    favoritesState = favoritesState,
                    onFavoritesAction = {},
                    onOpenGitHub = { false },
                )
            }
        }

        val inputBounds = rule.onNodeWithText("Repository keyword").fetchSemanticsNode().boundsInRoot
        val searchBounds = rule.onNodeWithText("Search").fetchSemanticsNode().boundsInRoot
        val filterBounds = rule.onNodeWithText("Sort: Best match").fetchSemanticsNode().boundsInRoot
        assertTrue(inputBounds.bottom <= searchBounds.top)
        assertTrue(searchBounds.bottom <= filterBounds.top)

        rule.onNodeWithText("Repository keyword").performTextInput("compiler")
        rule.onNodeWithText("Search").performClick()
        rule.onNodeWithText("Sort: Best match").performClick()
        rule.onNodeWithText("Most stars").performClick()
        rule.onNodeWithText("Sort: Most stars").assertIsDisplayed()

        rule.onNodeWithText("Language: Any").performClick()
        val input = rule.onNode(hasSetTextAction() and hasText("Programming language"))
        val apply = rule.onNodeWithText("Apply")
        input.performTextInput("C++\" stars:>100")
        apply.performClick()
        rule.onNodeWithText("Enter a language name without quotation marks or backslashes.").assertIsDisplayed()
        rule.runOnIdle { assertEquals(2, repository.requests.size) }

        input.performTextClearance()
        input.performTextInput("C++")
        apply.performClick()
        rule.onNodeWithText("Language: C++").assertIsDisplayed()

        rule.onNodeWithText("Language: C++").performClick()
        input.performTextClearance()
        apply.performClick()
        rule.onNodeWithText("Language: Any").assertIsDisplayed()

        val stars = SearchOptions(SearchSort.Stars)
        val filtered = stars.copy(language = requireNotNull(SearchLanguage.parse("C++")))
        val expected = listOf(SearchOptions(), stars, filtered, stars).map { SearchRequest("compiler", it) to 1 }
        rule.runOnIdle { assertEquals(expected, repository.requests) }
    }

    private class RecordingSearchRepository : RepositorySearch {
        val requests = mutableListOf<Pair<SearchRequest, Int>>()

        override suspend fun search(request: SearchRequest, page: Int): SearchOutcome {
            requests += request to page
            return SearchOutcome.Found(emptyList(), incomplete = false)
        }
    }
}
