package com.rafaelfelipeac.repoexplorer.app.navigation

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.PrimaryTabRow
import androidx.compose.material3.Tab
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.NavDestination.Companion.hasRoute
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.toRoute
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.ui.model.RepositoryFavoriteState
import com.rafaelfelipeac.repoexplorer.features.details.presentation.RepositoryDetailsScreen
import com.rafaelfelipeac.repoexplorer.features.details.presentation.RepositoryDetailsViewModel
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesAction
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesContent
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesScreen
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesUiState
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchAction
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchScreen
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchUiState
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsAction
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsScreen
import com.rafaelfelipeac.repoexplorer.features.settings.presentation.SettingsUiState
import kotlinx.coroutines.flow.StateFlow

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun RepoExplorerNavigation(
    searchState: StateFlow<SearchUiState>,
    settingsState: StateFlow<SettingsUiState>,
    onSettingsAction: (SettingsAction) -> Unit,
    onSearchAction: (SearchAction) -> Unit,
    favoritesState: StateFlow<FavoritesUiState>,
    onFavoritesAction: (FavoritesAction) -> Unit,
    onOpenGitHub: (String) -> Boolean,
    createDetailsViewModel: (Long) -> RepositoryDetailsViewModel,
    modifier: Modifier = Modifier,
) {
    val navController = rememberNavController()
    val searchListState = rememberLazyListState()
    val favoritesListState = rememberLazyListState()
    val entry by navController.currentBackStackEntryAsState()
    val inSearch = entry?.destination?.hasRoute<SearchRoute>() == true
    val inFavorites = entry?.destination?.hasRoute<FavoritesRoute>() == true

    Column(modifier) {
        if (inSearch || inFavorites) {
            TopAppBar(
                title = { Text(stringResource(R.string.app_name)) },
                actions = {
                    IconButton(onClick = { navController.navigate(SettingsRoute) { launchSingleTop = true } }) {
                        Icon(painterResource(R.drawable.ic_settings), contentDescription = stringResource(R.string.settings_title))
                    }
                },
            )
            PrimaryTabRow(selectedTabIndex = if (inFavorites) 1 else 0) {
                Tab(
                    selected = inSearch,
                    onClick = { if (inFavorites) navController.popBackStack() },
                    text = { Text(stringResource(R.string.navigation_search)) },
                )
                Tab(
                    selected = inFavorites,
                    onClick = { if (inSearch) navController.navigate(FavoritesRoute) { launchSingleTop = true } },
                    text = { Text(stringResource(R.string.navigation_favorites)) },
                )
            }
        }

        NavHost(
            navController,
            startDestination = SearchRoute,
            modifier = Modifier.fillMaxWidth().weight(1f),
        ) {
            composable<SettingsRoute> {
                val settings by settingsState.collectAsStateWithLifecycle()
                SettingsScreen(
                    state = settings,
                    onAction = onSettingsAction,
                    onBack = { navController.popBackStack() },
                )
            }
            composable<SearchRoute> {
                val state by searchState.collectAsStateWithLifecycle()
                val favorites by favoritesState.collectAsStateWithLifecycle()
                SearchScreen(
                    state = state,
                    onAction = onSearchAction,
                    onRepositorySelected = { id ->
                        navController.navigate(RepositoryDetailsRoute(id)) { launchSingleTop = true }
                    },
                    listState = searchListState,
                    favoriteState = favorites::favoriteStateFor,
                    onSetFavorite = { repository, saved ->
                        onFavoritesAction(FavoritesAction.SetSaved(repository, saved))
                    },
                    onRetryFavorites = { onFavoritesAction(FavoritesAction.RetryLoad) },
                )
            }
            composable<FavoritesRoute> {
                val state by favoritesState.collectAsStateWithLifecycle()
                FavoritesScreen(
                    content = state.content,
                    listState = favoritesListState,
                    favoriteState = state::favoriteStateFor,
                    onSetFavorite = { repository, saved ->
                        onFavoritesAction(FavoritesAction.SetSaved(repository, saved))
                    },
                    onRepositorySelected = { repository ->
                        navController.navigate(RepositoryDetailsRoute(repository.id)) {
                            launchSingleTop = true
                        }
                    },
                    onRetry = { onFavoritesAction(FavoritesAction.RetryLoad) },
                )
            }
            composable<RepositoryDetailsRoute> { detailsEntry ->
                val route = detailsEntry.toRoute<RepositoryDetailsRoute>()
                val model = viewModel<RepositoryDetailsViewModel>(viewModelStoreOwner = detailsEntry) {
                    createDetailsViewModel(route.repositoryId)
                }
                val state by model.state.collectAsStateWithLifecycle()
                val favorites by favoritesState.collectAsStateWithLifecycle()
                RepositoryDetailsScreen(
                    state = state,
                    onAction = model::onAction,
                    favorite = favorites.favoriteStateFor(route.repositoryId),
                    onSetFavorite = { snapshot, shouldSave ->
                        onFavoritesAction(FavoritesAction.SetSaved(snapshot, shouldSave))
                    },
                    onRetryFavorites = { onFavoritesAction(FavoritesAction.RetryLoad) },
                    onBack = { navController.popBackStack() },
                    onOpenGitHub = onOpenGitHub,
                )
            }
        }
    }
}

private fun FavoritesUiState.favoriteStateFor(id: Long): RepositoryFavoriteState = when (val current = content) {
    FavoritesContent.Loading -> RepositoryFavoriteState.Loading
    FavoritesContent.ReadFailed -> RepositoryFavoriteState.ReadFailed
    is FavoritesContent.Ready -> RepositoryFavoriteState.Ready(
        saved = current.contains(id),
        pending = id in pendingIds,
        failed = id in failedIds,
    )
}
