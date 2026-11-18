package com.rafaelfelipeac.repoexplorer.features.search.data

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.network.RepositoryDto
import com.rafaelfelipeac.repoexplorer.core.network.toRepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.network.toRepositorySummaryOrNull
import com.rafaelfelipeac.repoexplorer.features.search.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOutcome
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchSort
import java.time.Clock

private const val SEARCH_RESULT_LIMIT = 1_000
private val nextLink = Regex("<[^>]+>\\s*;\\s*rel=\"next\"")

internal class GitHubSearchRepository(
    private val api: GitHubSearchApi,
    private val clock: Clock = Clock.systemUTC(),
) : RepositorySearch {
    override suspend fun search(request: SearchRequest, page: Int): SearchOutcome = try {
        val sort = when (request.options.sort) {
            SearchSort.BestMatch -> null
            SearchSort.Stars -> "stars"
            SearchSort.Updated -> "updated"
        }
        val language = request.options.language
        val query = if (language == null) request.keyword else "${request.keyword} language:\"${language.name}\""
        val response = api.search(query, page, sort, order = sort?.let { "desc" })
        if (response.isSuccessful) {
            val hasNextLink = response.headers().values("Link").any(nextLink::containsMatchIn)
            response.body()?.toOutcome(page, hasNextLink) ?: SearchOutcome.Failed(RepositoryFailure.InvalidResponse)
        } else {
            SearchOutcome.Failed(response.toRepositoryFailure(clock))
        }
    } catch (failure: Exception) {
        SearchOutcome.Failed(failure.toRepositoryFailure())
    }

    private fun SearchResponseDto.toOutcome(page: Int, hasNextLink: Boolean): SearchOutcome {
        if (totalCount < 0 || items.any { it.toRepositorySummaryOrNull() == null }) {
            return SearchOutcome.Failed(RepositoryFailure.InvalidResponse)
        }

        val offset = (page - 1) * SEARCH_PAGE_SIZE
        val pageItems = items.take((SEARCH_RESULT_LIMIT - offset).coerceAtLeast(0))
        val repositories = pageItems.distinctBy { it.id }.mapNotNull(RepositoryDto::toRepositorySummaryOrNull)
        val atSearchLimit = offset + pageItems.size >= SEARCH_RESULT_LIMIT
        val hasNextPage = !atSearchLimit && items.size >= SEARCH_PAGE_SIZE && hasNextLink
        return SearchOutcome.Found(
            repositories = repositories,
            incomplete = incomplete,
            nextPage = if (hasNextPage) page + 1 else null,
            limitReached = atSearchLimit && totalCount > SEARCH_RESULT_LIMIT,
        )
    }
}
