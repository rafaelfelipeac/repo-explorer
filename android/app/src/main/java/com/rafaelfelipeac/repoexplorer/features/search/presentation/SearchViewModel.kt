package com.rafaelfelipeac.repoexplorer.features.search.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.features.search.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchFailure
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOptions
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOutcome
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.domain.canRetry
import java.time.Clock
import java.time.Instant
import kotlinx.coroutines.Job
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

internal class SearchViewModel(
    private val repository: RepositorySearch,
    private val clock: Clock = Clock.systemUTC(),
) : ViewModel() {
    private val mutableState = MutableStateFlow(SearchUiState())
    val state = mutableState.asStateFlow()

    private var searchJob: Job? = null
    private var nextSearchAt: Instant? = null

    fun onAction(action: SearchAction) {
        when (action) {
            is SearchAction.EditQuery -> mutableState.update {
                it.copy(query = action.query, queryRequired = false)
            }
            is SearchAction.ChangeSort -> updateOptions(state.value.options.copy(sort = action.sort))
            is SearchAction.ChangeLanguage -> updateOptions(state.value.options.copy(language = action.language))
            SearchAction.Submit -> submit()
            SearchAction.LoadNextPage -> {
                val results = state.value.status as? SearchStatus.Results ?: return
                val next = results.pagination as? SearchPagination.Available ?: return
                loadPage(results, next.page)
            }
            SearchAction.Retry -> retry()
        }
    }

    private fun retry() {
        when (val status = state.value.status) {
            is SearchStatus.Error -> if (status.failure.canRetry()) search(status.request)
            is SearchStatus.Results -> {
                val error = status.pagination as? SearchPagination.Error ?: return
                loadPage(status, error.page)
            }
            else -> Unit
        }
    }

    private fun updateOptions(options: SearchOptions) {
        val current = state.value
        if (options == current.options) return

        val request = current.status.request
        if (request == null) {
            mutableState.update { it.copy(options = options) }
        } else {
            search(request.copy(options = options))
        }
    }

    private fun submit() {
        val request = state.value.draftRequest
        if (request.keyword.isEmpty()) {
            mutableState.update { it.copy(queryRequired = true) }
            return
        }
        search(request)
    }

    private fun search(request: SearchRequest) {
        val retryAt = activeRateLimit()
        if (retryAt != null) {
            mutableState.update {
                it.copy(
                    queryRequired = false,
                    options = request.options,
                    status = SearchStatus.Error(request, SearchFailure.RateLimited(retryAt)),
                )
            }
            return
        }
        if (state.value.status == SearchStatus.Loading(request)) return

        mutableState.update {
            it.copy(queryRequired = false, options = request.options, status = SearchStatus.Loading(request))
        }
        requestPage(request, page = 1) { outcome ->
            when (outcome) {
                is SearchOutcome.Found -> if (outcome.repositories.isEmpty()) {
                    SearchStatus.Empty(request, outcome.incomplete)
                } else {
                    SearchStatus.Results(request, outcome.repositories, outcome.incomplete, outcome.pagination())
                }
                is SearchOutcome.Failed -> SearchStatus.Error(request, outcome.reason)
            }
        }
    }

    private fun loadPage(results: SearchStatus.Results, page: Int) {
        if (activeRateLimit() != null) return

        mutableState.update { it.copy(status = results.copy(pagination = SearchPagination.Loading)) }
        requestPage(results.request, page) { outcome ->
            when (outcome) {
                is SearchOutcome.Found -> results.copy(
                    repositories = (results.repositories + outcome.repositories).distinctBy { it.id },
                    incomplete = results.incomplete || outcome.incomplete,
                    pagination = outcome.pagination(),
                )
                is SearchOutcome.Failed -> results.copy(pagination = SearchPagination.Error(page, outcome.reason))
            }
        }
    }

    private fun requestPage(request: SearchRequest, page: Int, toStatus: (SearchOutcome) -> SearchStatus) {
        nextSearchAt = null
        searchJob?.cancel()
        searchJob = viewModelScope.launch {
            val outcome = repository.search(request, page)
            // Reject responses from superseded requests, even if the repository ignored cancellation.
            ensureActive()
            val failure = (outcome as? SearchOutcome.Failed)?.reason
            if (failure is SearchFailure.RateLimited) {
                nextSearchAt = failure.retryAt ?: clock.instant().plusSeconds(60)
            }
            val status = toStatus(outcome)
            mutableState.update { it.copy(status = status) }
        }
    }

    private fun activeRateLimit(): Instant? = nextSearchAt?.takeIf { clock.instant().isBefore(it) }

    private fun SearchOutcome.Found.pagination(): SearchPagination = when {
        nextPage != null -> SearchPagination.Available(nextPage)
        limitReached -> SearchPagination.LimitReached
        else -> SearchPagination.End
    }
}
