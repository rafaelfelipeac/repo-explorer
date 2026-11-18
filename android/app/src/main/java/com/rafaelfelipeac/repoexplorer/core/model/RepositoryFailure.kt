package com.rafaelfelipeac.repoexplorer.core.model

import java.time.Instant

internal sealed interface RepositoryFailure {
    data object Connectivity : RepositoryFailure
    data object Timeout : RepositoryFailure
    data object InvalidResponse : RepositoryFailure
    data object Unexpected : RepositoryFailure
    data class Http(val status: Int) : RepositoryFailure
    data class RateLimited(val retryAt: Instant?) : RepositoryFailure
}

internal fun RepositoryFailure.canRetry(): Boolean = when (this) {
    is RepositoryFailure.RateLimited -> false
    is RepositoryFailure.Http -> status == 408 || status in 500..599
    else -> true
}
