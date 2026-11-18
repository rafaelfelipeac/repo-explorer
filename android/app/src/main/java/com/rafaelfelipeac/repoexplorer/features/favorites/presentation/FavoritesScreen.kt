package com.rafaelfelipeac.repoexplorer.features.favorites.presentation

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme.typography
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.core.ui.components.RepositoryCard
import com.rafaelfelipeac.repoexplorer.core.ui.components.RetryMessage
import com.rafaelfelipeac.repoexplorer.core.ui.model.RepositoryFavoriteState
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ScreenPadding
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingLg

@Composable
internal fun FavoritesScreen(
    content: FavoritesContent,
    listState: LazyListState,
    onRepositorySelected: (RepositorySummary) -> Unit,
    favoriteState: (Long) -> RepositoryFavoriteState,
    onSetFavorite: (RepositorySummary, Boolean) -> Unit,
    onRetry: () -> Unit,
) {
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        state = listState,
        contentPadding = PaddingValues(ScreenPadding),
        verticalArrangement = Arrangement.spacedBy(SpacingLg),
    ) {
        item {
            Text(
                stringResource(R.string.favorites_heading),
                modifier = Modifier.semantics { heading() },
                style = typography.headlineMedium,
            )
        }
        when (content) {
            FavoritesContent.Loading -> item { CircularProgressIndicator() }
            FavoritesContent.ReadFailed -> item {
                RetryMessage(stringResource(R.string.favorites_load_error), onRetry)
            }
            is FavoritesContent.Ready -> if (content.repositories.isEmpty()) {
                item { Text(stringResource(R.string.favorites_empty)) }
            } else {
                items(content.repositories, key = { it.id }) { repository ->
                    RepositoryCard(
                        repository = repository,
                        favorite = favoriteState(repository.id),
                        onSetFavorite = { onSetFavorite(repository, it) },
                        onRetryFavorites = onRetry,
                        onClick = { onRepositorySelected(repository) },
                    )
                }
            }
        }
    }
}
