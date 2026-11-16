package com.rafaelfelipeac.repoexplorer.presentation.favorites

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import com.rafaelfelipeac.repoexplorer.presentation.RepositoryCard

@Composable
internal fun FavoritesScreen(
    content: FavoritesContent,
    listState: LazyListState,
    onRepositorySelected: (RepositorySummary) -> Unit,
    onRetry: () -> Unit,
) {
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        state = listState,
        contentPadding = PaddingValues(20.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        item {
            Text(
                stringResource(R.string.favorites_heading),
                modifier = Modifier.semantics { heading() },
                style = MaterialTheme.typography.headlineMedium,
            )
        }
        when (content) {
            FavoritesContent.Loading -> item { CircularProgressIndicator() }
            FavoritesContent.ReadFailed -> item { FavoritesLoadFailure(onRetry) }
            is FavoritesContent.Ready -> if (content.repositories.isEmpty()) {
                item { Text(stringResource(R.string.favorites_empty)) }
            } else {
                items(content.repositories, key = { it.id }) { repository ->
                    RepositoryCard(repository, onClick = { onRepositorySelected(repository) })
                }
            }
        }
    }
}

@Composable
internal fun FavoritesLoadFailure(onRetry: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(
            stringResource(R.string.favorites_load_error),
            color = MaterialTheme.colorScheme.error,
        )
        Button(onClick = onRetry) { Text(stringResource(R.string.action_retry)) }
    }
}
