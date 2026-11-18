package com.rafaelfelipeac.repoexplorer.app.navigation

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.PrimaryTabRow
import androidx.compose.material3.Tab
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavDestination.Companion.hasRoute
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.toRoute
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.features.details.presentation.RepositoryDetailsScreen
import com.rafaelfelipeac.repoexplorer.features.details.presentation.RepositoryFavoriteState
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesAction
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesContent
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesScreen
import com.rafaelfelipeac.repoexplorer.features.favorites.presentation.FavoritesUiState
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchAction
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchScreen
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchStatus
import com.rafaelfelipeac.repoexplorer.features.search.presentation.SearchUiState
import kotlinx.coroutines.flow.StateFlow

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun RepoExplorerNavigation(
    searchState: StateFlow<SearchUiState>,
    onSearchAction: (SearchAction) -> Unit,
    favoritesState: StateFlow<FavoritesUiState>,
    onFavoritesAction: (FavoritesAction) -> Unit,
    onOpenGitHub: (String) -> Boolean,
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
            composable<SearchRoute> {
                val state by searchState.collectAsStateWithLifecycle()
                SearchScreen(
                    state = state,
                    onAction = onSearchAction,
                    onRepositorySelected = { id ->
                        navController.navigate(RepositoryDetailsRoute(id)) { launchSingleTop = true }
                    },
                    listState = searchListState,
                )
            }
            composable<FavoritesRoute> {
                val state by favoritesState.collectAsStateWithLifecycle()
                FavoritesScreen(
                    content = state.content,
                    listState = favoritesListState,
                    onRepositorySelected = { repository ->
                        onFavoritesAction(FavoritesAction.Select(repository))
                        navController.navigate(RepositoryDetailsRoute(repository.id, fromFavorites = true)) {
                            launchSingleTop = true
                        }
                    },
                    onRetry = { onFavoritesAction(FavoritesAction.RetryLoad) },
                )
            }
            composable<RepositoryDetailsRoute> { detailsEntry ->
                val route = detailsEntry.toRoute<RepositoryDetailsRoute>()
                val search by searchState.collectAsStateWithLifecycle()
                val favorites by favoritesState.collectAsStateWithLifecycle()
                val id = route.repositoryId
                val saved = (favorites.content as? FavoritesContent.Ready)?.repositories?.firstOrNull { it.id == id }
                val repository = if (route.fromFavorites) {
                    favorites.selected?.takeIf { it.id == id } ?: saved
                } else {
                    (search.status as? SearchStatus.Results)?.repositories?.firstOrNull { it.id == id } ?: saved
                }
                RepositoryDetailsScreen(
                    repository = repository,
                    loadingRepository = repository == null && favorites.content == FavoritesContent.Loading,
                    favorite = favorites.favoriteStateFor(id),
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
