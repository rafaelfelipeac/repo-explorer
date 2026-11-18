package com.rafaelfelipeac.repoexplorer.core.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme.colorScheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingSm

@Composable
internal fun RetryMessage(message: String, onRetry: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(SpacingSm)) {
        Text(message, color = colorScheme.error)
        Button(onClick = onRetry) { Text(stringResource(R.string.action_retry)) }
    }
}
