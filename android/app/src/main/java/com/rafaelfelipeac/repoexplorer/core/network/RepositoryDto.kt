package com.rafaelfelipeac.repoexplorer.core.network

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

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
