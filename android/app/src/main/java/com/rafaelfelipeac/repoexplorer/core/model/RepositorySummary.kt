package com.rafaelfelipeac.repoexplorer.core.model

import java.time.Instant

internal data class RepositorySummary(
    val id: Long,
    val name: String,
    val owner: String,
    val description: String?,
    val language: String?,
    val stars: Long,
    val forks: Long,
    val gitHubUrl: String?,
    val updatedAt: Instant?,
)
