package com.rafaelfelipeac.repoexplorer.features.search.presentation

import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchLanguage
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchSort

internal sealed interface SearchAction {
    data class EditQuery(val query: String) : SearchAction
    data class ChangeSort(val sort: SearchSort) : SearchAction
    data class ChangeLanguage(val language: SearchLanguage?) : SearchAction
    data object Submit : SearchAction
    data object LoadNextPage : SearchAction
    data object Retry : SearchAction
}
