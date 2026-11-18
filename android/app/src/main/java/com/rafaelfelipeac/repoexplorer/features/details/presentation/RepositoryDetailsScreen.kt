package com.rafaelfelipeac.repoexplorer.features.details.presentation

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme.colorScheme
import androidx.compose.material3.MaterialTheme.typography
import androidx.compose.material3.OutlinedButton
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
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.core.ui.components.RetryMessage
import com.rafaelfelipeac.repoexplorer.core.ui.format.formatLocalOrNull
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ScreenPadding
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingLg
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingSm
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingXs
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

@Composable
internal fun RepositoryDetailsScreen(
    repository: RepositorySummary?,
    loadingRepository: Boolean,
    favorite: RepositoryFavoriteState,
    onSetFavorite: (RepositorySummary, Boolean) -> Unit,
    onRetryFavorites: () -> Unit,
    onBack: () -> Unit,
    onOpenGitHub: (String) -> Boolean,
) {
    Column(Modifier.fillMaxSize()) {
        TextButton(
            onClick = onBack,
            modifier = Modifier.padding(start = SpacingSm),
        ) {
            Text(stringResource(R.string.details_back))
        }
        if (repository == null) {
            Text(
                text = stringResource(if (loadingRepository) R.string.favorites_loading else R.string.details_unavailable),
                modifier = Modifier.padding(ScreenPadding),
                style = typography.bodyLarge,
            )
        } else {
            RepositoryDetails(repository, favorite, onSetFavorite, onRetryFavorites, onOpenGitHub)
        }
    }
}

@Composable
private fun RepositoryDetails(
    repository: RepositorySummary,
    favorite: RepositoryFavoriteState,
    onSetFavorite: (RepositorySummary, Boolean) -> Unit,
    onRetryFavorites: () -> Unit,
    onOpenGitHub: (String) -> Boolean,
) {
    var openFailed by rememberSaveable(repository.id) { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(ScreenPadding),
        verticalArrangement = Arrangement.spacedBy(SpacingLg),
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(SpacingXs)) {
            Text(
                text = repository.name,
                modifier = Modifier.semantics { heading() },
                style = typography.headlineMedium,
            )
            Text(
                text = stringResource(R.string.repository_owner, repository.owner),
                style = typography.titleMedium,
            )
        }
        repository.description?.let { Text(it, style = typography.bodyLarge) }
        HorizontalDivider()
        Column(verticalArrangement = Arrangement.spacedBy(SpacingSm)) {
            repository.language?.let { Text(stringResource(R.string.repository_language, it)) }
            Text(stringResource(R.string.repository_stars, repository.stars))
            Text(stringResource(R.string.details_forks, repository.forks))
            val updated = repository.updatedAt?.formatLocalOrNull(DateTimeFormatter.ofLocalizedDate(FormatStyle.MEDIUM))
            updated?.let { Text(stringResource(R.string.details_updated, it)) }
        }
        FavoriteControl(favorite, { onSetFavorite(repository, it) }, onRetryFavorites)
        HorizontalDivider()
        val url = repository.gitHubUrl
        if (url == null) {
            Text(stringResource(R.string.details_link_unavailable))
        } else {
            SelectionContainer {
                Text(url, style = typography.bodyMedium)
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
                    color = colorScheme.error,
                )
            }
        }
    }
}

@Composable
private fun FavoriteControl(
    state: RepositoryFavoriteState,
    onSetFavorite: (Boolean) -> Unit,
    onRetry: () -> Unit,
) {
    when (state) {
        RepositoryFavoriteState.Loading -> Text(stringResource(R.string.favorites_loading))
        RepositoryFavoriteState.ReadFailed -> RetryMessage(stringResource(R.string.favorites_load_error), onRetry)
        is RepositoryFavoriteState.Ready -> {
            Column(verticalArrangement = Arrangement.spacedBy(SpacingXs)) {
                OutlinedButton(
                    onClick = { onSetFavorite(!state.saved) },
                    enabled = !state.pending,
                ) {
                    val label = when {
                        state.pending -> R.string.favorites_saving
                        state.saved -> R.string.favorites_remove
                        else -> R.string.favorites_add
                    }
                    Text(stringResource(label))
                }
                if (state.failed) {
                    Text(
                        stringResource(R.string.favorites_update_error),
                        modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                        color = colorScheme.error,
                    )
                }
            }
        }
    }
}
