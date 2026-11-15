package com.rafaelfelipeac.repoexplorer.presentation.search

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.rafaelfelipeac.repoexplorer.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import com.rafaelfelipeac.repoexplorer.domain.SearchFailure
import com.rafaelfelipeac.repoexplorer.domain.SearchOutcome
import java.time.Clock
import java.time.Instant
import kotlinx.coroutines.Job
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

internal data class SearchUiState(
    val query: String = "",
    val queryRequired: Boolean = false,
    val status: SearchStatus = SearchStatus.Idle,
)

internal sealed interface SearchStatus {
    data object Idle : SearchStatus
    data class Loading(val query: String) : SearchStatus
    data class Results(
        val query: String,
        val repositories: List<RepositorySummary>,
        val incomplete: Boolean,
    ) : SearchStatus
    data class Empty(val query: String, val incomplete: Boolean) : SearchStatus
    data class Error(val query: String, val failure: SearchFailure) : SearchStatus
}

internal sealed interface SearchAction {
    data class EditQuery(val query: String) : SearchAction
    data object Submit : SearchAction
    data object Retry : SearchAction
}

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
            SearchAction.Submit -> submit()
            SearchAction.Retry -> {
                val error = state.value.status as? SearchStatus.Error ?: return
                if (error.failure.canRetry()) search(error.query)
            }
        }
    }

    private fun submit() {
        val query = state.value.query.trim()
        if (query.isEmpty()) {
            mutableState.update { it.copy(queryRequired = true) }
            return
        }
        search(query)
    }

    private fun search(query: String) {
        val retryAt = nextSearchAt
        if (retryAt != null && clock.instant().isBefore(retryAt)) {
            mutableState.update {
                it.copy(queryRequired = false, status = SearchStatus.Error(query, SearchFailure.RateLimited(retryAt)))
            }
            return
        }
        if (state.value.status == SearchStatus.Loading(query)) return

        nextSearchAt = null
        searchJob?.cancel()
        mutableState.update {
            it.copy(queryRequired = false, status = SearchStatus.Loading(query))
        }

        searchJob = viewModelScope.launch {
            val outcome = repository.search(query)
            // Also reject late results from calls that did not cooperate with cancellation.
            ensureActive()
            val status = when (outcome) {
                is SearchOutcome.Found -> if (outcome.repositories.isEmpty()) {
                    SearchStatus.Empty(query, outcome.incomplete)
                } else {
                    SearchStatus.Results(query, outcome.repositories, outcome.incomplete)
                }
                is SearchOutcome.Failed -> {
                    if (outcome.reason is SearchFailure.RateLimited) {
                        nextSearchAt = outcome.reason.retryAt ?: clock.instant().plusSeconds(60)
                    }
                    SearchStatus.Error(query, outcome.reason)
                }
            }
            mutableState.update { it.copy(status = status) }
        }
    }
}

internal fun SearchFailure.canRetry(): Boolean = when (this) {
    is SearchFailure.RateLimited -> false
    is SearchFailure.Http -> status == 408 || status in 500..599
    else -> true
}
