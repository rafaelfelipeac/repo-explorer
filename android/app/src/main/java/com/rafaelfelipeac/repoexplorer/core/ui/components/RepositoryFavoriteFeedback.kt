package com.rafaelfelipeac.repoexplorer.core.ui.components

import androidx.compose.material3.MaterialTheme.colorScheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.ui.model.RepositoryFavoriteState

@Composable
internal fun RepositoryFavoriteFeedback(state: RepositoryFavoriteState, onRetry: () -> Unit) {
    when (state) {
        RepositoryFavoriteState.Loading -> Text(stringResource(R.string.favorites_loading))
        RepositoryFavoriteState.ReadFailed -> RetryMessage(stringResource(R.string.favorites_load_error), onRetry)
        is RepositoryFavoriteState.Ready -> if (state.failed) {
            Text(
                text = stringResource(R.string.favorites_update_error),
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                color = colorScheme.error,
            )
        }
    }
}
