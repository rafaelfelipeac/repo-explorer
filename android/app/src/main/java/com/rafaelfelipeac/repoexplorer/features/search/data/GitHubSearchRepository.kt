package com.rafaelfelipeac.repoexplorer.features.search.data

import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import com.rafaelfelipeac.repoexplorer.core.network.validatedRepositoryUrl
import com.rafaelfelipeac.repoexplorer.features.search.domain.RepositorySearch
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchFailure
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchOutcome
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchRequest
import com.rafaelfelipeac.repoexplorer.features.search.domain.SearchSort
import java.io.IOException
import java.io.InterruptedIOException
import java.time.Clock
import java.time.Instant
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeParseException
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.serialization.SerializationException
import retrofit2.Response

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
            response.body()?.toOutcome(page, hasNextLink) ?: SearchOutcome.Failed(SearchFailure.InvalidResponse)
        } else {
            SearchOutcome.Failed(response.toFailure())
        }
    } catch (cancelled: CancellationException) {
        throw cancelled
    } catch (_: SerializationException) {
        SearchOutcome.Failed(SearchFailure.InvalidResponse)
    } catch (_: InterruptedIOException) {
        currentCoroutineContext().ensureActive()
        SearchOutcome.Failed(SearchFailure.Timeout)
    } catch (_: IOException) {
        currentCoroutineContext().ensureActive()
        SearchOutcome.Failed(SearchFailure.Connectivity)
    } catch (_: Exception) {
        SearchOutcome.Failed(SearchFailure.Unexpected)
    }

    private fun SearchResponseDto.toOutcome(page: Int, hasNextLink: Boolean): SearchOutcome {
        if (totalCount < 0 || items.any { !it.hasValidMetadata() }) {
            return SearchOutcome.Failed(SearchFailure.InvalidResponse)
        }

        val offset = (page - 1) * SEARCH_PAGE_SIZE
        val pageItems = items.take((SEARCH_RESULT_LIMIT - offset).coerceAtLeast(0))
        val repositories = pageItems.distinctBy { it.id }.map { item ->
            RepositorySummary(
                id = item.id,
                name = item.name,
                owner = item.owner.login,
                description = item.description?.takeIf(String::isNotBlank),
                language = item.language?.takeIf(String::isNotBlank),
                stars = item.stars,
                forks = item.forks,
                gitHubUrl = validatedRepositoryUrl(item.htmlUrl, item.owner.login, item.name),
                updatedAt = item.updatedAt?.toInstantOrNull(),
            )
        }
        val atSearchLimit = offset + pageItems.size >= SEARCH_RESULT_LIMIT
        val hasNextPage = !atSearchLimit && items.size >= SEARCH_PAGE_SIZE && hasNextLink
        return SearchOutcome.Found(
            repositories = repositories,
            incomplete = incomplete,
            nextPage = if (hasNextPage) page + 1 else null,
            limitReached = atSearchLimit && totalCount > SEARCH_RESULT_LIMIT,
        )
    }

    private fun RepositoryDto.hasValidMetadata(): Boolean =
        id > 0 && name.isNotBlank() && owner.login.isNotBlank() && stars >= 0 && forks >= 0 &&
            fullName.equals("${owner.login}/$name", ignoreCase = true)

    private fun String.toInstantOrNull(): Instant? = try {
        Instant.parse(this)
    } catch (_: DateTimeParseException) {
        null
    }

    private fun Response<SearchResponseDto>.toFailure(): SearchFailure {
        val status = code()
        val headers = headers()
        val retryAfter = headers["Retry-After"]
        val primaryLimitReached = headers["X-RateLimit-Remaining"] == "0"

        // A plain 403 is a permission error. GitHub may also signal a secondary limit in the body.
        val rateMessage = errorBody()?.use { body ->
            if (status == 403 && retryAfter == null && !primaryLimitReached) {
                try {
                    githubJson.decodeFromString<GitHubErrorDto>(body.string()).message
                } catch (_: SerializationException) {
                    null
                }
            } else {
                null
            }
        }
        val rateLimited = status == 429 ||
            (status == 403 && (retryAfter != null || primaryLimitReached || rateMessage.isRateLimitMessage()))
        if (!rateLimited) return SearchFailure.Http(status)

        val retryAt = retryAfter?.toRetryInstant()
        val resetAt = if (primaryLimitReached) {
            headers["X-RateLimit-Reset"]?.toLongOrNull()?.let {
                runCatching { Instant.ofEpochSecond(it) }.getOrNull()
            }
        } else {
            null
        }
        val now = clock.instant()
        val nextAttempt = listOfNotNull(retryAt, resetAt).maxOrNull()?.takeIf { it.isAfter(now) }
        return SearchFailure.RateLimited(nextAttempt)
    }

    private fun String.toRetryInstant(): Instant? {
        val seconds = toLongOrNull()
        return if (seconds != null) {
            runCatching { clock.instant().plusSeconds(seconds) }.getOrNull()
        } else {
            runCatching { ZonedDateTime.parse(this, DateTimeFormatter.RFC_1123_DATE_TIME).toInstant() }.getOrNull()
        }
    }

    private fun String?.isRateLimitMessage(): Boolean =
        this?.contains("rate limit", ignoreCase = true) == true
}
