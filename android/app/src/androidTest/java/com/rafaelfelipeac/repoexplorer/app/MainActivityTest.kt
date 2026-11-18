package com.rafaelfelipeac.repoexplorer.app

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.rafaelfelipeac.repoexplorer.MainActivity
import com.rafaelfelipeac.repoexplorer.R
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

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
}
