package com.rafaelfelipeac.repoexplorer.core.ui.components

import androidx.compose.foundation.layout.size
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconToggleButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.ui.model.RepositoryFavoriteState
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ProgressIndicatorSize
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ProgressIndicatorStrokeWidth

@Composable
internal fun RepositoryFavoriteButton(
    repositoryName: String,
    state: RepositoryFavoriteState,
    onSetFavorite: (Boolean) -> Unit,
    onRetry: () -> Unit,
) {
    val ready = state as? RepositoryFavoriteState.Ready
    val saved = ready?.saved == true
    val pending = ready?.pending == true
    val label = when {
        state == RepositoryFavoriteState.Loading -> R.string.favorites_loading
        state == RepositoryFavoriteState.ReadFailed -> R.string.favorites_load_error_retry
        pending -> R.string.favorites_saving
        saved -> R.string.favorites_remove_repository
        else -> R.string.favorites_add_repository
    }
    IconToggleButton(
        checked = saved,
        enabled = state != RepositoryFavoriteState.Loading && !pending,
        onCheckedChange = { checked ->
            if (state == RepositoryFavoriteState.ReadFailed) onRetry() else onSetFavorite(checked)
        },
    ) {
        Icon(
            painter = painterResource(if (saved) R.drawable.ic_star else R.drawable.ic_star_outline),
            contentDescription = stringResource(label, repositoryName),
        )
        if (pending) {
            CircularProgressIndicator(
                modifier = Modifier.size(ProgressIndicatorSize),
                strokeWidth = ProgressIndicatorStrokeWidth,
            )
        }
    }
}
