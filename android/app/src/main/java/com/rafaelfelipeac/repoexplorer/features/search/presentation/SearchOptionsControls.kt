package com.rafaelfelipeac.repoexplorer.features.search.presentation

import androidx.annotation.StringRes
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.ui.theme.Dimens.SpacingSm
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchLanguage
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOptions
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchSort

@Composable
internal fun SearchOptionsControls(options: SearchOptions, onAction: (SearchAction) -> Unit) {
    var showSort by remember { mutableStateOf(false) }
    var showLanguage by rememberSaveable { mutableStateOf(false) }

    Row(horizontalArrangement = Arrangement.spacedBy(SpacingSm)) {
        Box(Modifier.weight(1f)) {
            OutlinedButton(onClick = { showSort = true }, modifier = Modifier.fillMaxWidth()) {
                Text(stringResource(R.string.search_sort_option, stringResource(options.sort.label)))
            }
            DropdownMenu(expanded = showSort, onDismissRequest = { showSort = false }) {
                SearchSort.entries.forEach { sort ->
                    DropdownMenuItem(
                        text = { Text(stringResource(sort.label)) },
                        onClick = {
                            showSort = false
                            onAction(SearchAction.ChangeSort(sort))
                        },
                        modifier = Modifier.semantics { selected = sort == options.sort },
                    )
                }
            }
        }
        OutlinedButton(onClick = { showLanguage = true }, modifier = Modifier.weight(1f)) {
            val language = options.language?.name ?: stringResource(R.string.search_language_any)
            Text(stringResource(R.string.search_language_option, language))
        }
    }

    if (showLanguage) {
        LanguageDialog(
            language = options.language,
            onApply = {
                showLanguage = false
                onAction(SearchAction.ChangeLanguage(it))
            },
            onDismiss = { showLanguage = false },
        )
    }
}

@Composable
private fun LanguageDialog(
    language: SearchLanguage?,
    onApply: (SearchLanguage?) -> Unit,
    onDismiss: () -> Unit,
) {
    var input by rememberSaveable { mutableStateOf(language?.name.orEmpty()) }
    var invalid by rememberSaveable { mutableStateOf(false) }
    val apply = {
        val parsed = SearchLanguage.parse(input)
        if (parsed != null || input.isBlank()) onApply(parsed) else invalid = true
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(stringResource(R.string.search_language_title)) },
        text = {
            OutlinedTextField(
                value = input,
                onValueChange = {
                    input = it
                    invalid = false
                },
                modifier = Modifier.fillMaxWidth(),
                label = { Text(stringResource(R.string.search_language_label)) },
                supportingText = {
                    val message = if (invalid) R.string.search_language_invalid else R.string.search_language_hint
                    Text(stringResource(message))
                },
                isError = invalid,
                singleLine = true,
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Done),
                keyboardActions = KeyboardActions(onDone = { apply() }),
            )
        },
        confirmButton = {
            TextButton(onClick = apply) { Text(stringResource(R.string.action_apply)) }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text(stringResource(R.string.action_cancel)) }
        },
    )
}

@get:StringRes
private val SearchSort.label: Int
    get() = when (this) {
        SearchSort.BestMatch -> R.string.search_sort_best_match
        SearchSort.Stars -> R.string.search_sort_stars
        SearchSort.Updated -> R.string.search_sort_updated
    }
