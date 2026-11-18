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
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme.colorScheme
import androidx.compose.material3.MaterialTheme.typography
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.core.model.canRetry
import com.rafaelfelipeac.repoexplorer.core.ui.components.RepositoryFavoriteButton
import com.rafaelfelipeac.repoexplorer.core.ui.components.RepositoryFavoriteFeedback
import com.rafaelfelipeac.repoexplorer.core.ui.format.formatLocalOrNull
import com.rafaelfelipeac.repoexplorer.core.ui.format.repositoryFailureMessage
import com.rafaelfelipeac.repoexplorer.core.ui.model.RepositoryFavoriteState
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ScreenPadding
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingLg
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingSm
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingXs
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun RepositoryDetailsScreen(
    state: RepositoryDetailsUiState,
    onAction: (RepositoryDetailsAction) -> Unit,
    favorite: RepositoryFavoriteState,
    onSetFavorite: (RepositorySummary, Boolean) -> Unit,
    onRetryFavorites: () -> Unit,
    onBack: () -> Unit,
    onOpenGitHub: (String) -> Boolean,
) {
    val repository = (state as? RepositoryDetailsUiState.Loaded)?.repository
    Column(Modifier.fillMaxSize()) {
        TopAppBar(
            title = {},
            navigationIcon = {
                IconButton(onClick = onBack) {
                    Icon(painterResource(R.drawable.ic_arrow_back), contentDescription = stringResource(R.string.details_back))
                }
            },
            actions = {
                if (repository != null) {
                    RepositoryFavoriteButton(
                        repositoryName = repository.owner + "/" + repository.name,
                        state = favorite,
                        onSetFavorite = { onSetFavorite(repository, it) },
                        onRetry = onRetryFavorites,
                    )
                }
            },
        )
        when (state) {
            RepositoryDetailsUiState.Loading -> Column(
                modifier = Modifier.padding(ScreenPadding),
                verticalArrangement = Arrangement.spacedBy(SpacingSm),
            ) {
                CircularProgressIndicator()
                Text(stringResource(R.string.details_loading))
            }
            is RepositoryDetailsUiState.Error -> DetailsError(state.failure) {
                onAction(RepositoryDetailsAction.Retry)
            }
            is RepositoryDetailsUiState.Loaded -> RepositoryDetails(
                repository = state.repository,
                favorite = favorite,
                offline = state.offline,
                onRetry = { onAction(RepositoryDetailsAction.Retry) },
                onRetryFavorites = onRetryFavorites,
                onOpenGitHub = onOpenGitHub,
            )
        }
    }
}

@Composable
private fun RepositoryDetails(
    repository: RepositorySummary,
    favorite: RepositoryFavoriteState,
    offline: Boolean,
    onRetry: () -> Unit,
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
        if (offline) {
            Text(stringResource(R.string.details_saved_offline))
            Button(onClick = onRetry) { Text(stringResource(R.string.action_retry)) }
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
        RepositoryFavoriteFeedback(favorite, onRetryFavorites)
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
private fun DetailsError(failure: RepositoryFailure, onRetry: () -> Unit) {
    Column(
        modifier = Modifier.padding(ScreenPadding),
        verticalArrangement = Arrangement.spacedBy(SpacingSm),
    ) {
        Text(
            text = stringResource(R.string.details_load_error),
            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            style = typography.titleMedium,
        )
        val message = if (failure == RepositoryFailure.Http(404)) {
            stringResource(R.string.details_not_found)
        } else {
            repositoryFailureMessage(failure)
        }
        Text(message)
        if (failure.canRetry() || failure is RepositoryFailure.RateLimited) {
            Button(onClick = onRetry) { Text(stringResource(R.string.action_retry)) }
        }
    }
}
