package com.rafaelfelipeac.repoexplorer.core.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme.typography
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingLg
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingXs

@Composable
internal fun RepositoryCard(repository: RepositorySummary, onClick: () -> Unit) {
    Card(onClick = onClick, modifier = Modifier.fillMaxWidth()) {
        Column(
            modifier = Modifier.padding(SpacingLg),
            verticalArrangement = Arrangement.spacedBy(SpacingXs),
        ) {
            Text(repository.name, style = typography.titleLarge)
            Text(
                stringResource(R.string.repository_owner, repository.owner),
                style = typography.bodyMedium,
            )
            repository.description?.let { Text(it, style = typography.bodyMedium) }
            repository.language?.let { Text(stringResource(R.string.repository_language, it)) }
            Text(stringResource(R.string.repository_stars, repository.stars))
        }
    }
}
