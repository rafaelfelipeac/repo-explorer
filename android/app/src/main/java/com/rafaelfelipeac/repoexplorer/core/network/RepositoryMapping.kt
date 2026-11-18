package com.rafaelfelipeac.repoexplorer.core.network

import com.rafaelfelipeac.repoexplorer.core.model.RepositorySummary
import java.time.Instant
import java.time.format.DateTimeParseException

internal fun RepositoryDto.toRepositorySummaryOrNull(): RepositorySummary? {
    if (!hasValidMetadata()) return null
    return RepositorySummary(
        id = id,
        name = name,
        owner = owner.login,
        description = description?.takeIf(String::isNotBlank),
        language = language?.takeIf(String::isNotBlank),
        stars = stars,
        forks = forks,
        gitHubUrl = validatedRepositoryUrl(htmlUrl, owner.login, name),
        updatedAt = updatedAt?.toInstantOrNull(),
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
