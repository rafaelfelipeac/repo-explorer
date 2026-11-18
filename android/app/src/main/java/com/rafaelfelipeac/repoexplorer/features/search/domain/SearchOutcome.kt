package com.rafaelfelipeac.repoexplorer.features.search.domain

import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import java.time.Instant

internal sealed interface SearchOutcome {
    data class Found(
        val repositories: List<RepositorySummary>,
        val incomplete: Boolean,
        val nextPage: Int? = null,
        val limitReached: Boolean = false,
    ) : SearchOutcome

    data class Failed(val reason: SearchFailure) : SearchOutcome
}

internal sealed interface SearchFailure {
    data object Connectivity : SearchFailure
    data object Timeout : SearchFailure
    data object InvalidResponse : SearchFailure
    data object Unexpected : SearchFailure
    data class Http(val status: Int) : SearchFailure
    data class RateLimited(val retryAt: Instant?) : SearchFailure
}

internal fun SearchFailure.canRetry(): Boolean = when (this) {
    is SearchFailure.RateLimited -> false
    is SearchFailure.Http -> status == 408 || status in 500..599
    else -> true
}
