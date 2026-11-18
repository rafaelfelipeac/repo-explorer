package com.rafaelfelipeac.repoexplorer

import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.material3.MaterialTheme.colorScheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.luminance
import androidx.core.net.toUri
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.ui.theme.RepoExplorerTheme
import com.rafaelfelipeac.repoexplorer.features.details.presentation.RepositoryDetailsViewModel
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesViewModel
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchViewModel
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsViewModel
import org.koin.android.ext.android.getKoin
import org.koin.androidx.viewmodel.ext.android.viewModel
import org.koin.core.parameter.parametersOf

class MainActivity : ComponentActivity() {
    private val searchViewModel: SearchViewModel by viewModel()
    private val favoritesViewModel: FavoritesViewModel by viewModel()
    private val settingsViewModel: SettingsViewModel by viewModel()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val settings by settingsViewModel.state.collectAsStateWithLifecycle()
            RepoExplorerTheme(theme = settings.theme) {
                val darkTheme = colorScheme.background.luminance() < 0.5f
                SideEffect {
                    val bars = if (darkTheme) {
                        SystemBarStyle.dark(Color.TRANSPARENT)
                    } else {
                        SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT)
                    }
                    enableEdgeToEdge(statusBarStyle = bars, navigationBarStyle = bars)
                }
                Surface(modifier = Modifier.fillMaxSize()) {
                    RepoExplorerNavigation(
                        searchState = searchViewModel.state,
                        settingsState = settingsViewModel.state,
                        onSettingsAction = settingsViewModel::onAction,
                        onSearchAction = searchViewModel::onAction,
                        favoritesState = favoritesViewModel.state,
                        onFavoritesAction = favoritesViewModel::onAction,
                        onOpenGitHub = ::openGitHub,
                        createDetailsViewModel = { id ->
                            getKoin().get<RepositoryDetailsViewModel> { parametersOf(id) }
                        },
                        modifier = Modifier
                            .fillMaxSize()
                            .safeDrawingPadding(),
                    )
                }
            }
        }
    }

    private fun openGitHub(url: String): Boolean = try {
        startActivity(Intent(Intent.ACTION_VIEW, url.toUri()).addCategory(Intent.CATEGORY_BROWSABLE))
        true
    } catch (_: ActivityNotFoundException) {
        false
    } catch (_: SecurityException) {
        false
    }
}
