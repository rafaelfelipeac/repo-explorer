package com.rafaelfelipeac.repoexplorer.features.search.domain

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary

internal sealed interface SearchOutcome {
    data class Found(
        val repositories: List<RepositorySummary>,
        val incomplete: Boolean,
        val nextPage: Int? = null,
        val limitReached: Boolean = false,
    ) : SearchOutcome

    data class Failed(val reason: RepositoryFailure) : SearchOutcome
}
