package com.rafaelfelipeac.repoexplorer.domain

import java.time.Instant

internal interface RepositorySearch {
    suspend fun search(request: SearchRequest, page: Int = 1): SearchOutcome
}

internal data class SearchRequest(
    val keyword: String,
    val options: SearchOptions = SearchOptions(),
)

internal data class SearchOptions(
    val sort: SearchSort = SearchSort.BestMatch,
    val language: SearchLanguage? = null,
)

internal enum class SearchSort {
    BestMatch,
    Stars,
    Updated,
}

@JvmInline
internal value class SearchLanguage private constructor(val name: String) {
    companion object {
        fun parse(input: String): SearchLanguage? {
            val name = input.trim()
            if (name.isEmpty() || name.any { it == '"' || it == '\\' || it.isISOControl() }) return null
            return SearchLanguage(name)
        }
    }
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
