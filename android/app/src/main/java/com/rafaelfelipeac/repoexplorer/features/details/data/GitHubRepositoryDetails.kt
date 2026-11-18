package com.rafaelfelipeac.repoexplorer.features.details.data

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.network.toRepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.network.toRepositorySummaryOrNull
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetails
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetailsOutcome
import java.time.Clock

internal class GitHubRepositoryDetails(
    private val api: GitHubDetailsApi,
    private val clock: Clock = Clock.systemUTC(),
) : RepositoryDetails {
    override suspend fun load(repositoryId: Long): RepositoryDetailsOutcome {
        if (repositoryId <= 0) return RepositoryDetailsOutcome.Failed(RepositoryFailure.Http(404))
        return try {
            val response = api.repository(repositoryId)
            if (response.isSuccessful) {
                val repository = response.body()?.toRepositorySummaryOrNull()?.takeIf { it.id == repositoryId }
                if (repository == null) {
                    RepositoryDetailsOutcome.Failed(RepositoryFailure.InvalidResponse)
                } else {
                    RepositoryDetailsOutcome.Found(repository)
                }
            } else {
                RepositoryDetailsOutcome.Failed(response.toRepositoryFailure(clock))
            }
        } catch (failure: Exception) {
            RepositoryDetailsOutcome.Failed(failure.toRepositoryFailure())
        }
    }
}
