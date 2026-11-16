package com.rafaelfelipeac.repoexplorer.presentation.details

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.OutlinedButton
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import com.rafaelfelipeac.repoexplorer.presentation.favorites.FavoritesAction
import com.rafaelfelipeac.repoexplorer.presentation.favorites.FavoritesContent
import com.rafaelfelipeac.repoexplorer.presentation.favorites.FavoritesLoadFailure
import com.rafaelfelipeac.repoexplorer.presentation.favorites.FavoritesUiState
import com.rafaelfelipeac.repoexplorer.presentation.formatLocalOrNull
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

@Composable
internal fun RepositoryDetailsScreen(
    repository: RepositorySummary?,
    loadingRepository: Boolean,
    favorites: FavoritesUiState,
    onFavoritesAction: (FavoritesAction) -> Unit,
    onBack: () -> Unit,
    onOpenGitHub: (String) -> Boolean,
) {
    Column(Modifier.fillMaxSize()) {
        TextButton(
            onClick = onBack,
            modifier = Modifier.padding(start = 8.dp),
        ) {
            Text(stringResource(R.string.details_back))
        }
        if (repository == null) {
            Text(
                text = stringResource(if (loadingRepository) R.string.favorites_loading else R.string.details_unavailable),
                modifier = Modifier.padding(20.dp),
                style = MaterialTheme.typography.bodyLarge,
            )
        } else {
            RepositoryDetails(repository, favorites, onFavoritesAction, onOpenGitHub)
        }
    }
}

@Composable
private fun RepositoryDetails(
    repository: RepositorySummary,
    favorites: FavoritesUiState,
    onFavoritesAction: (FavoritesAction) -> Unit,
    onOpenGitHub: (String) -> Boolean,
) {
    var openFailed by rememberSaveable(repository.id) { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(20.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(
                text = repository.name,
                modifier = Modifier.semantics { heading() },
                style = MaterialTheme.typography.headlineMedium,
            )
            Text(
                text = stringResource(R.string.repository_owner, repository.owner),
                style = MaterialTheme.typography.titleMedium,
            )
        }
        repository.description?.let { Text(it, style = MaterialTheme.typography.bodyLarge) }
        HorizontalDivider()
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            repository.language?.let { Text(stringResource(R.string.repository_language, it)) }
            Text(stringResource(R.string.repository_stars, repository.stars))
            Text(stringResource(R.string.details_forks, repository.forks))
            val updated = repository.updatedAt?.formatLocalOrNull(DateTimeFormatter.ofLocalizedDate(FormatStyle.MEDIUM))
            updated?.let { Text(stringResource(R.string.details_updated, it)) }
        }
        FavoriteControl(repository, favorites, onFavoritesAction)
        HorizontalDivider()
        val url = repository.gitHubUrl
        if (url == null) {
            Text(stringResource(R.string.details_link_unavailable))
        } else {
            SelectionContainer {
                Text(url, style = MaterialTheme.typography.bodyMedium)
            }
            Button(
                onClick = { openFailed = !onOpenGitHub(url) },
                modifier = Modifier.align(Alignment.Start),
            ) {
                Text(stringResource(R.string.details_open_github))
            }
            if (openFailed) {
                Text(
                    text = stringResource(R.string.details_link_open_failed),
                    modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                    color = MaterialTheme.colorScheme.error,
                )
            }
        }
    }
}

@Composable
private fun FavoriteControl(
    repository: RepositorySummary,
    state: FavoritesUiState,
    onAction: (FavoritesAction) -> Unit,
) {
    when (val content = state.content) {
        FavoritesContent.Loading -> Text(stringResource(R.string.favorites_loading))
        FavoritesContent.ReadFailed -> FavoritesLoadFailure { onAction(FavoritesAction.RetryLoad) }
        is FavoritesContent.Ready -> {
            val saved = content.contains(repository.id)
            val pending = repository.id in state.pendingIds
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                OutlinedButton(
                    onClick = { onAction(FavoritesAction.SetSaved(repository, !saved)) },
                    enabled = !pending,
                ) {
                    val label = when {
                        pending -> R.string.favorites_saving
                        saved -> R.string.favorites_remove
                        else -> R.string.favorites_add
                    }
                    Text(stringResource(label))
                }
                if (repository.id in state.failedIds) {
                    Text(
                        stringResource(R.string.favorites_update_error),
                        modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                        color = MaterialTheme.colorScheme.error,
                    )
                }
            }
        }
    }
}
