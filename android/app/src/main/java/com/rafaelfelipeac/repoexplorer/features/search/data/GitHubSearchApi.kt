package com.rafaelfelipeac.repoexplorer.features.search.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import okhttp3.HttpUrl
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import retrofit2.Response
import retrofit2.Retrofit
import retrofit2.converter.kotlinx.serialization.asConverterFactory
import retrofit2.http.GET
import retrofit2.http.Headers
import retrofit2.http.Query

internal const val SEARCH_PAGE_SIZE = 30

internal val githubJson = Json { ignoreUnknownKeys = true }

internal fun githubSearchApi(baseUrl: HttpUrl, client: OkHttpClient): GitHubSearchApi =
    Retrofit.Builder()
        .baseUrl(baseUrl)
        .client(client)
        .addConverterFactory(githubJson.asConverterFactory("application/json".toMediaType()))
        .build()
        .create(GitHubSearchApi::class.java)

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

@Serializable
internal data class RepositoryDto(
    val id: Long,
    val name: String,
    @SerialName("full_name") val fullName: String,
    val owner: OwnerDto,
    val description: String? = null,
    val language: String? = null,
    @SerialName("stargazers_count") val stars: Long,
    @SerialName("forks_count") val forks: Long,
    @SerialName("html_url") val htmlUrl: String,
    @SerialName("updated_at") val updatedAt: String? = null,
)

@Serializable
internal data class OwnerDto(val login: String)

@Serializable
internal data class GitHubErrorDto(val message: String? = null)
