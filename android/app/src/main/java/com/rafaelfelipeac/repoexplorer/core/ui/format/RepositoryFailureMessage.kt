package com.rafaelfelipeac.repoexplorer.core.ui.format

import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import com.rafaelfelipeac.repoexplorer.R
import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

@Composable
internal fun repositoryFailureMessage(failure: RepositoryFailure): String = when (failure) {
    RepositoryFailure.Connectivity -> stringResource(R.string.search_error_connection)
    RepositoryFailure.Timeout -> stringResource(R.string.search_error_timeout)
    RepositoryFailure.InvalidResponse -> stringResource(R.string.search_error_response)
    RepositoryFailure.Unexpected -> stringResource(R.string.search_error_unexpected)
    is RepositoryFailure.Http -> stringResource(
        when (failure.status) {
            408 -> R.string.search_error_timeout
            422 -> R.string.search_error_query
            in 500..599 -> R.string.search_error_server
            else -> R.string.search_error_api
        },
    )
    is RepositoryFailure.RateLimited -> {
        val retryAt = failure.retryAt?.formatLocalOrNull(DateTimeFormatter.ofLocalizedDateTime(FormatStyle.SHORT))
        if (retryAt == null) {
            stringResource(R.string.search_error_rate_limit)
        } else {
            stringResource(R.string.search_error_rate_limit_until, retryAt)
        }
    }
}
