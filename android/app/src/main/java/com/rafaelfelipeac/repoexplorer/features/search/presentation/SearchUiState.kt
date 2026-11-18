package com.rafaelfelipeac.repoexplorer.features.search.presentation

import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchFailure
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOptions
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest

internal data class SearchUiState(
    val query: String = "",
    val queryRequired: Boolean = false,
    val options: SearchOptions = SearchOptions(),
    val status: SearchStatus = SearchStatus.Idle,
) {
    val draftRequest: SearchRequest
        get() = SearchRequest(query.trim(), options)
}

internal sealed interface SearchStatus {
    val request: SearchRequest?

    data object Idle : SearchStatus {
        override val request: SearchRequest? = null
    }
    data class Loading(override val request: SearchRequest) : SearchStatus
    data class Results(
        override val request: SearchRequest,
        val repositories: List<RepositorySummary>,
        val incomplete: Boolean,
        val pagination: SearchPagination = SearchPagination.End,
    ) : SearchStatus
    data class Empty(override val request: SearchRequest, val incomplete: Boolean) : SearchStatus
    data class Error(override val request: SearchRequest, val failure: SearchFailure) : SearchStatus
}

internal sealed interface SearchPagination {
    data object End : SearchPagination
    data object LimitReached : SearchPagination
    data object Loading : SearchPagination
    data class Available(val page: Int) : SearchPagination
    data class Error(val page: Int, val failure: SearchFailure) : SearchPagination
}
