package com.rafaelfelipeac.repoexplorer.features.details.data

import com.rafaelfelipeac.repoexplorer.core.network.RepositoryDto
import retrofit2.Response
import retrofit2.http.GET
import retrofit2.http.Headers
import retrofit2.http.Path

internal interface GitHubDetailsApi {
    @GET("repositories/{repository_id}")
    @Headers(
        "Accept: application/vnd.github+json",
        "X-GitHub-Api-Version: 2026-03-10",
        "User-Agent: RepoExplorer-Android",
    )
    suspend fun repository(@Path("repository_id") repositoryId: Long): Response<RepositoryDto>
}
