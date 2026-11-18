package com.rafaelfelipeac.repoexplorer

import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.material3.Surface
import androidx.compose.ui.Modifier
import androidx.core.net.toUri
import com.rafaelfelipeac.repoexplorer.app.navigation.RepoExplorerNavigation
import com.rafaelfelipeac.repoexplorer.core.ui.theme.RepoExplorerTheme
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesViewModel
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchViewModel
import org.koin.androidx.viewmodel.ext.android.viewModel

class MainActivity : ComponentActivity() {
    private val searchViewModel: SearchViewModel by viewModel()
    private val favoritesViewModel: FavoritesViewModel by viewModel()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            RepoExplorerTheme {
                Surface(modifier = Modifier.fillMaxSize()) {
                    RepoExplorerNavigation(
                        searchState = searchViewModel.state,
                        onSearchAction = searchViewModel::onAction,
                        favoritesState = favoritesViewModel.state,
                        onFavoritesAction = favoritesViewModel::onAction,
                        onOpenGitHub = ::openGitHub,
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
