package com.rafaelfelipeac.repoexplorer.features.settings.presentation

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme.colorScheme
import androidx.compose.material3.MaterialTheme.typography
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.model.AppTheme
import com.rafaelfelipeac.repoexplorer.core.ui.components.RetryMessage
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.ScreenPadding
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingLg
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingSm

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun SettingsScreen(state: SettingsUiState, onAction: (SettingsAction) -> Unit, onBack: () -> Unit) {
    Column(Modifier.fillMaxSize()) {
        TopAppBar(
            title = { Text(stringResource(R.string.settings_title)) },
            navigationIcon = {
                IconButton(onClick = onBack) {
                    Icon(painterResource(R.drawable.ic_arrow_back), contentDescription = stringResource(R.string.details_back))
                }
            },
        )
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(ScreenPadding),
            verticalArrangement = Arrangement.spacedBy(SpacingLg),
        ) {
            Text(
                text = stringResource(R.string.settings_theme),
                modifier = Modifier.semantics { heading() },
                style = typography.titleLarge,
            )
            when {
                state.loading -> {
                    CircularProgressIndicator()
                    Text(stringResource(R.string.settings_loading))
                }
                state.loadFailed -> RetryMessage(stringResource(R.string.settings_load_error)) {
                    onAction(SettingsAction.RetryLoad)
                }
                else -> {
                    Column(Modifier.selectableGroup()) {
                        AppTheme.entries.forEach { theme ->
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .selectable(
                                        selected = state.theme == theme,
                                        enabled = !state.saving,
                                        role = Role.RadioButton,
                                        onClick = { onAction(SettingsAction.SelectTheme(theme)) },
                                    )
                                    .padding(SpacingLg),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(SpacingSm),
                            ) {
                                RadioButton(selected = state.theme == theme, onClick = null, enabled = !state.saving)
                                Text(stringResource(theme.label))
                            }
                        }
                    }
                    if (state.saving) {
                        Text(
                            stringResource(R.string.settings_saving),
                            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                        )
                    }
                    if (state.saveFailed) {
                        Text(
                            text = stringResource(R.string.settings_save_error),
                            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                            color = colorScheme.error,
                        )
                    }
                }
            }
        }
    }
}

@get:StringRes
private val AppTheme.label: Int
    get() = when (this) {
        AppTheme.System -> R.string.settings_theme_system
        AppTheme.Light -> R.string.settings_theme_light
        AppTheme.Dark -> R.string.settings_theme_dark
    }
