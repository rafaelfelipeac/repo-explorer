package com.rafaelfelipeac.repoexplorer.presentation

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary

@Composable
internal fun RepositoryCard(repository: RepositorySummary, onClick: () -> Unit) {
    Card(onClick = onClick, modifier = Modifier.fillMaxWidth()) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(repository.name, style = MaterialTheme.typography.titleLarge)
            Text(
                stringResource(R.string.repository_owner, repository.owner),
                style = MaterialTheme.typography.bodyMedium,
            )
            repository.description?.let { Text(it, style = MaterialTheme.typography.bodyMedium) }
            repository.language?.let { Text(stringResource(R.string.repository_language, it)) }
            Text(stringResource(R.string.repository_stars, repository.stars))
        }
    }
}
