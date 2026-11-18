package com.rafaelfelipeac.repoexplorer.core.network

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import java.io.IOException
import java.io.InterruptedIOException
import java.time.Clock
import java.time.Instant
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.serialization.SerializationException
import retrofit2.Response

internal suspend fun Exception.toRepositoryFailure(): RepositoryFailure {
    if (this is CancellationException) throw this
    currentCoroutineContext().ensureActive()
    return when (this) {
        is SerializationException -> RepositoryFailure.InvalidResponse
        is InterruptedIOException -> RepositoryFailure.Timeout
        is IOException -> RepositoryFailure.Connectivity
        else -> RepositoryFailure.Unexpected
    }
}

internal fun Response<*>.toRepositoryFailure(clock: Clock): RepositoryFailure {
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
    if (!rateLimited) return RepositoryFailure.Http(status)

    val retryAt = retryAfter?.toRetryInstant(clock)
    val resetAt = if (primaryLimitReached) {
        headers["X-RateLimit-Reset"]?.toLongOrNull()?.let {
            runCatching { Instant.ofEpochSecond(it) }.getOrNull()
        }
    } else {
        null
    }
    val now = clock.instant()
    val nextAttempt = listOfNotNull(retryAt, resetAt).maxOrNull()?.takeIf { it.isAfter(now) }
    return RepositoryFailure.RateLimited(nextAttempt)
}

private fun String.toRetryInstant(clock: Clock): Instant? {
    val seconds = toLongOrNull()
    return if (seconds != null) {
        runCatching { clock.instant().plusSeconds(seconds) }.getOrNull()
    } else {
        runCatching { ZonedDateTime.parse(this, DateTimeFormatter.RFC_1123_DATE_TIME).toInstant() }.getOrNull()
    }
}

private fun String?.isRateLimitMessage(): Boolean =
    this?.contains("rate limit", ignoreCase = true) == true
