package com.rafaelfelipeac.repoexplorer.features.settings.presentation

import android.content.res.Configuration
import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme.colorScheme
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.model.AppTheme
import com.rafaelfelipeac.repoexplorer.core.ui.theme.RepoExplorerTheme
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesUiState
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchUiState
import com.rafaelfelipeac.repoexplorer.features.settings.domain.SettingsRepository
import java.io.IOException
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class SettingsNavigationTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private var backgroundIsDark = false
    private var systemDark by mutableStateOf(false)

    @Test
    fun changesTheWholeAppThemeAndReturnsToThePreviousDestination() {
        val store = FakeSettings()
        val model = SettingsViewModel(store)
        try {
            showApp(model)
            rule.onNodeWithContentDescription("Settings").performClick()
            awaitOptions()
            rule.onNodeWithText("System default").assertIsSelected()
            rule.onNodeWithText("Dark").performClick()
            rule.onNodeWithText("Dark").assertIsSelected()
            rule.runOnIdle { assertEquals(true, backgroundIsDark) }

            rule.onNodeWithContentDescription("Back").performClick()
            rule.onNodeWithText("existing query").assertIsDisplayed()
            rule.runOnIdle { assertEquals(true, backgroundIsDark) }
            rule.onNodeWithText("Favorites").performClick()
            rule.onNodeWithContentDescription("Settings").performClick()
            rule.onNodeWithText("Light").performClick()
            rule.onNodeWithText("Light").assertIsSelected()
            rule.runOnIdle {
                systemDark = true
            }
            rule.runOnIdle { assertEquals(false, backgroundIsDark) }
            rule.onNodeWithText("System default").performClick()
            rule.onNodeWithText("System default").assertIsSelected()
            rule.runOnIdle { assertEquals(true, backgroundIsDark) }
            rule.runOnIdle { systemDark = false }
            rule.runOnIdle { assertEquals(false, backgroundIsDark) }

            rule.onNodeWithContentDescription("Back").performClick()
            rule.onNodeWithText("Saved repositories").assertIsDisplayed()
        } finally {
            model.viewModelScope.cancel()
        }
    }

    @Test
    fun showsASaveFailureAndKeepsThePreviouslySelectedTheme() {
        val store = FakeSettings()
        store.failWrites = true
        val model = SettingsViewModel(store)
        try {
            showApp(model)
            rule.onNodeWithContentDescription("Settings").performClick()
            awaitOptions()
            rule.onNodeWithText("Dark").performClick()
            rule.onNodeWithText("Couldn’t save the theme. Try again.").assertIsDisplayed()
            rule.onNodeWithText("System default").assertIsSelected()
            rule.runOnIdle { assertEquals(false, backgroundIsDark) }
            rule.runOnIdle { store.failWrites = false }
            rule.onNodeWithText("Dark").performClick()
            rule.onNodeWithText("Dark").assertIsSelected()
            rule.runOnIdle { assertEquals(true, backgroundIsDark) }
        } finally {
            model.viewModelScope.cancel()
        }
    }

    private fun awaitOptions() {
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithText("System default").fetchSemanticsNodes().isNotEmpty()
        }
    }

    private fun showApp(model: SettingsViewModel) {
        val search = MutableStateFlow(SearchUiState(query = "existing query"))
        val favorites = MutableStateFlow(FavoritesUiState())
        rule.setContent {
            val state by model.state.collectAsStateWithLifecycle()
            val configuration = Configuration(LocalConfiguration.current).apply {
                uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
                    if (systemDark) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
            }
            CompositionLocalProvider(LocalConfiguration provides configuration) {
                RepoExplorerTheme(theme = state.theme) {
                    val background = colorScheme.background
                    SideEffect { backgroundIsDark = background.luminance() < 0.5f }
                    RepoExplorerNavigation(
                        searchState = search,
                        favoritesState = favorites,
                        settingsState = model.state,
                        onSettingsAction = model::onAction,
                        onSearchAction = {},
                        onFavoritesAction = {},
                        onOpenGitHub = { false },
                        createDetailsViewModel = { error("Unexpected navigation to Details") },
                    )
                }
            }
        }
    }

    private class FakeSettings : SettingsRepository {
        val theme = MutableStateFlow(AppTheme.System)
        var failWrites = false

        override fun observeTheme() = theme
        override suspend fun setTheme(theme: AppTheme) {
            if (failWrites) throw IOException("write failed")
            this.theme.value = theme
        }
    }
}
