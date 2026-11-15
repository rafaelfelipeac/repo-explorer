package com.rafaelfelipeac.repoexplorer.presentation.search

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.unit.dp
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import com.rafaelfelipeac.repoexplorer.domain.SearchFailure
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

@Composable
internal fun SearchScreen(
    state: SearchUiState,
    onAction: (SearchAction) -> Unit,
    modifier: Modifier = Modifier,
) {
    val focusManager = LocalFocusManager.current
    val submit = {
        if (state.query.isNotBlank()) focusManager.clearFocus()
        onAction(SearchAction.Submit)
    }
    val status = state.status

    LazyColumn(
        modifier = modifier,
        contentPadding = PaddingValues(20.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        item {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(
                    text = stringResource(R.string.app_name),
                    modifier = Modifier.semantics { heading() },
                    style = MaterialTheme.typography.headlineMedium,
                )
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
                    enabled = status != SearchStatus.Loading(state.query.trim()),
                ) {
                    Text(stringResource(R.string.search_submit))
                }
            }
        }

        when (status) {
            SearchStatus.Idle -> item {
                SearchMessage(stringResource(R.string.search_idle))
            }
            is SearchStatus.Loading -> item {
                Row(
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    CircularProgressIndicator(Modifier.size(24.dp), strokeWidth = 3.dp)
                    SearchMessage(stringResource(R.string.search_loading, status.query))
                }
            }
            is SearchStatus.Empty -> item {
                val message = if (status.incomplete) {
                    R.string.search_partial_empty
                } else {
                    R.string.search_empty
                }
                SearchMessage(stringResource(message, status.query))
            }
            is SearchStatus.Error -> item {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    SearchMessage(stringResource(R.string.search_error_title, status.query))
                    Text(failureMessage(status.failure), style = MaterialTheme.typography.bodyMedium)
                    if (status.failure.canRetry()) {
                        Button(onClick = { onAction(SearchAction.Retry) }) {
                            Text(stringResource(R.string.search_retry))
                        }
                    }
                }
            }
            is SearchStatus.Results -> {
                item {
                    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        SearchMessage(stringResource(R.string.search_results, status.query))
                        if (status.incomplete) {
                            Text(stringResource(R.string.search_partial_results))
                        }
                    }
                }
                items(status.repositories, key = { it.id }) { repository ->
                    RepositoryCard(repository)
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
        style = MaterialTheme.typography.titleMedium,
    )
}

@Composable
private fun RepositoryCard(repository: RepositorySummary) {
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(repository.name, style = MaterialTheme.typography.titleLarge)
            Text(
                stringResource(R.string.search_result_owner, repository.owner),
                style = MaterialTheme.typography.bodyMedium,
            )
            repository.description?.let { Text(it, style = MaterialTheme.typography.bodyMedium) }
            repository.language?.let { Text(stringResource(R.string.search_result_language, it)) }
            Text(stringResource(R.string.search_result_stars, repository.stars))
        }
    }
}

@Composable
private fun failureMessage(failure: SearchFailure): String = when (failure) {
    SearchFailure.Connectivity -> stringResource(R.string.search_error_connection)
    SearchFailure.Timeout -> stringResource(R.string.search_error_timeout)
    SearchFailure.InvalidResponse -> stringResource(R.string.search_error_response)
    SearchFailure.Unexpected -> stringResource(R.string.search_error_unexpected)
    is SearchFailure.Http -> stringResource(
        when (failure.status) {
            408 -> R.string.search_error_timeout
            422 -> R.string.search_error_query
            in 500..599 -> R.string.search_error_server
            else -> R.string.search_error_api
        },
    )
    is SearchFailure.RateLimited -> {
        val locale = LocalConfiguration.current.locales[0]
        val retryAt = failure.retryAt?.let {
            runCatching {
                DateTimeFormatter.ofLocalizedDateTime(FormatStyle.SHORT)
                    .withLocale(locale)
                    .withZone(ZoneId.systemDefault())
                    .format(it)
            }.getOrNull()
        }
        if (retryAt == null) {
            stringResource(R.string.search_error_rate_limit)
        } else {
            stringResource(R.string.search_error_rate_limit_until, retryAt)
        }
    }
}
