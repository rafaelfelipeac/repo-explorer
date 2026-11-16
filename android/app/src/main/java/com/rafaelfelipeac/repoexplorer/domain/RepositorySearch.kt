package com.rafaelfelipeac.repoexplorer.domain

import java.time.Instant

internal interface RepositorySearch {
    suspend fun search(query: String): SearchOutcome
}

internal data class RepositorySummary(
    val id: Long,
    val name: String,
    val owner: String,
    val description: String?,
    val language: String?,
    val stars: Long,
    val forks: Long,
    val gitHubUrl: String?,
    val updatedAt: Instant?,
)

internal sealed interface SearchOutcome {
    data class Found(
        val repositories: List<RepositorySummary>,
        val incomplete: Boolean,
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
