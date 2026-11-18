package com.rafaelfelipeac.repoexplorer.features.search.data

import com.rafaelfelipeac.repoexplorer.core.network.RepositoryDto
import com.rafaelfelipeac.repoexplorer.core.network.githubRetrofit
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import okhttp3.HttpUrl
import okhttp3.OkHttpClient
import retrofit2.Response
import retrofit2.http.GET
import retrofit2.http.Headers
import retrofit2.http.Query

internal const val SEARCH_PAGE_SIZE = 30

internal fun githubSearchApi(baseUrl: HttpUrl, client: OkHttpClient): GitHubSearchApi =
    githubRetrofit(baseUrl, client).create(GitHubSearchApi::class.java)

internal interface GitHubSearchApi {
    @GET("search/repositories")
    @Headers(
        "Accept: application/vnd.github+json",
        "X-GitHub-Api-Version: 2026-03-10",
        "User-Agent: RepoExplorer-Android",
    )
    suspend fun search(
        @Query("q") query: String,
        @Query("page") page: Int,
        @Query("sort") sort: String?,
        @Query("order") order: String?,
        @Query("per_page") pageSize: Int = SEARCH_PAGE_SIZE,
    ): Response<SearchResponseDto>
}

@Serializable
internal data class SearchResponseDto(
    @SerialName("total_count") val totalCount: Long,
    @SerialName("incomplete_results") val incomplete: Boolean,
    val items: List<RepositoryDto>,
)
