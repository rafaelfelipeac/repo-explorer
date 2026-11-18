package com.rafaelfelipeac.repoexplorer.features.search.presentation

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme.typography
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.core.model.canRetry
import com.rafaelfelipeac.repoexplorer.core.ui.components.RepositoryCard
import com.rafaelfelipeac.repoexplorer.core.ui.format.repositoryFailureMessage
import com.rafaelfelipeac.repoexplorer.core.ui.model.RepositoryFavoriteState
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ProgressIndicatorSize
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ProgressIndicatorStrokeWidth
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ScreenPadding
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingLg
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingMd
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingSm
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingXs
import kotlinx.coroutines.flow.first

private const val PREFETCH_DISTANCE = 4

@Composable
internal fun SearchScreen(
    state: SearchUiState,
    onAction: (SearchAction) -> Unit,
    onRepositorySelected: (Long) -> Unit,
    favoriteState: (Long) -> RepositoryFavoriteState,
    onSetFavorite: (RepositorySummary, Boolean) -> Unit,
    onRetryFavorites: () -> Unit,
    listState: LazyListState,
    modifier: Modifier = Modifier,
) {
    val focusManager = LocalFocusManager.current
    val submit = {
        if (state.query.isNotBlank()) focusManager.clearFocus()
        onAction(SearchAction.Submit)
    }
    val status = state.status
    if (status is SearchStatus.Results && status.pagination is SearchPagination.Available) {
        val page = status.pagination.page
        LaunchedEffect(listState, status.request, page) {
            // The query controls and result heading are the first two list items.
            val itemCount = status.repositories.size + 2
            snapshotFlow {
                val layout = listState.layoutInfo
                val lastVisible = layout.visibleItemsInfo.lastOrNull()?.index ?: -1
                layout.totalItemsCount == itemCount && lastVisible >= itemCount - 1 - PREFETCH_DISTANCE
            }.first { it }
            onAction(SearchAction.LoadNextPage)
        }
    }

    if (status is SearchStatus.Loading) {
        LaunchedEffect(listState, status.request) { listState.scrollToItem(0) }
    }

    LazyColumn(
        modifier = modifier,
        state = listState,
        contentPadding = PaddingValues(ScreenPadding),
        verticalArrangement = Arrangement.spacedBy(SpacingLg),
    ) {
        item {
            Column(verticalArrangement = Arrangement.spacedBy(SpacingMd)) {
                OutlinedTextField(
                    value = state.query,
                    onValueChange = { onAction(SearchAction.EditQuery(it)) },
                    modifier = Modifier.fillMaxWidth(),
                    label = { Text(stringResource(R.string.search_query_label)) },
                    supportingText = if (state.queryRequired) {
                        { Text(stringResource(R.string.search_query_required)) }
                    } else {
                        null
                    },
                    isError = state.queryRequired,
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                    keyboardActions = KeyboardActions(onSearch = { submit() }),
                )
                Button(
                    onClick = submit,
                    enabled = status != SearchStatus.Loading(state.draftRequest),
                ) {
                    Text(stringResource(R.string.search_submit))
                }
                SearchOptionsControls(state.options, onAction)
            }
        }

        when (status) {
            SearchStatus.Idle -> item {
                SearchMessage(stringResource(R.string.search_idle))
            }
            is SearchStatus.Loading -> item {
                Row(
                    horizontalArrangement = Arrangement.spacedBy(SpacingMd),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    CircularProgressIndicator(Modifier.size(ProgressIndicatorSize), strokeWidth = ProgressIndicatorStrokeWidth)
                    SearchMessage(stringResource(R.string.search_loading, status.request.keyword))
                }
            }
            is SearchStatus.Empty -> item {
                val message = if (status.incomplete) {
                    R.string.search_partial_empty
                } else {
                    R.string.search_empty
                }
                SearchMessage(stringResource(message, status.request.keyword))
            }
            is SearchStatus.Error -> item {
                Column(verticalArrangement = Arrangement.spacedBy(SpacingSm)) {
                    SearchMessage(stringResource(R.string.search_error_title, status.request.keyword))
                    Text(repositoryFailureMessage(status.failure), style = typography.bodyMedium)
                    if (status.failure.canRetry()) {
                        Button(onClick = { onAction(SearchAction.Retry) }) {
                            Text(stringResource(R.string.action_retry))
                        }
                    }
                }
            }
            is SearchStatus.Results -> {
                item {
                    Column(verticalArrangement = Arrangement.spacedBy(SpacingXs)) {
                        SearchMessage(stringResource(R.string.search_results, status.request.keyword))
                        if (status.incomplete) {
                            Text(stringResource(R.string.search_partial_results))
                        }
                    }
                }
                items(status.repositories, key = { it.id }) { repository ->
                    RepositoryCard(
                        repository = repository,
                        favorite = favoriteState(repository.id),
                        onSetFavorite = { onSetFavorite(repository, it) },
                        onRetryFavorites = onRetryFavorites,
                        onClick = { onRepositorySelected(repository.id) },
                    )
                }
                when (val pagination = status.pagination) {
                    SearchPagination.End, is SearchPagination.Available -> Unit
                    SearchPagination.LimitReached -> item {
                        SearchMessage(stringResource(R.string.search_page_limit))
                    }
                    SearchPagination.Loading -> item {
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(SpacingMd),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            CircularProgressIndicator(Modifier.size(ProgressIndicatorSize), strokeWidth = ProgressIndicatorStrokeWidth)
                            SearchMessage(stringResource(R.string.search_page_loading))
                        }
                    }
                    is SearchPagination.Error -> item {
                        Column(verticalArrangement = Arrangement.spacedBy(SpacingSm)) {
                            SearchMessage(stringResource(R.string.search_page_error))
                            Text(repositoryFailureMessage(pagination.failure), style = typography.bodyMedium)
                            Button(onClick = { onAction(SearchAction.Retry) }) {
                                Text(stringResource(R.string.action_retry))
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun SearchMessage(text: String) {
    Text(
        text = text,
        modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        style = typography.titleMedium,
    )
}
