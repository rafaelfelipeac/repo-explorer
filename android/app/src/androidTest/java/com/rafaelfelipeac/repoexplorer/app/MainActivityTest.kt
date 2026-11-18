package com.rafaelfelipeac.repoexplorer.app

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isSelected
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.core.view.WindowCompat
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.MainActivity
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.features.settings.domain.SettingsRepository
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.koin.android.ext.android.getKoin

@RunWith(AndroidJUnit4::class)
class MainActivityTest {
    @get:Rule
    val composeRule = createAndroidComposeRule<MainActivity>()

    @Test
    fun launcherDisplaysAppName() {
        val appName = composeRule.activity.getString(R.string.app_name)
        composeRule.onNodeWithText(appName).assertIsDisplayed()
    }

    @Test
    fun blankSearchShowsValidation() {
        val search = composeRule.activity.getString(R.string.search_submit)
        val validation = composeRule.activity.getString(R.string.search_query_required)

        composeRule.onNodeWithText(search).performClick()
        composeRule.onNodeWithText(validation).assertIsDisplayed()
    }

    @Test
    fun changingThemeUpdatesStatusAndNavigationBarContrast() {
        val store = composeRule.activity.getKoin().get<SettingsRepository>()
        val original = runBlocking { store.observeTheme().first() }
        try {
            composeRule.onNodeWithContentDescription("Settings").performClick()
            composeRule.onNodeWithText("Dark").performClick()
            composeRule.waitUntil(timeoutMillis = 5_000) {
                composeRule.onAllNodes(hasText("Dark") and isSelected()).fetchSemanticsNodes().isNotEmpty()
            }
            composeRule.onNodeWithText("Dark").assertIsSelected()
            composeRule.runOnIdle {
                val controller = WindowCompat.getInsetsController(composeRule.activity.window, composeRule.activity.window.decorView)
                assertFalse(controller.isAppearanceLightStatusBars)
                assertFalse(controller.isAppearanceLightNavigationBars)
            }
            composeRule.onNodeWithText("Light").performClick()
            composeRule.waitUntil(timeoutMillis = 5_000) {
                composeRule.onAllNodes(hasText("Light") and isSelected()).fetchSemanticsNodes().isNotEmpty()
            }
            composeRule.onNodeWithText("Light").assertIsSelected()
            composeRule.runOnIdle {
                val controller = WindowCompat.getInsetsController(composeRule.activity.window, composeRule.activity.window.decorView)
                assertTrue(controller.isAppearanceLightStatusBars)
                assertTrue(controller.isAppearanceLightNavigationBars)
            }
        } finally {
            runBlocking { store.setTheme(original) }
        }
    }
}
