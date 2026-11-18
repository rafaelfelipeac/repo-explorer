package com.rafaelfelipeac.repoexplorer.core.network

import java.net.URI
import java.net.URISyntaxException

internal fun validatedRepositoryUrl(candidate: String, owner: String, name: String): String? {
    if (!owner.isGitHubPathSegment() || !name.isGitHubPathSegment()) return null

    val uri = try {
        URI(candidate)
    } catch (_: URISyntaxException) {
        return null
    }

    val authority = uri.rawAuthority

    if (!uri.scheme.equals("https", ignoreCase = true) ||
        !(authority.equals("github.com", ignoreCase = true) || authority.equals("github.com:443", ignoreCase = true)) ||
        uri.rawQuery != null ||
        uri.rawFragment != null ||
        !uri.rawPath.equals("/$owner/$name", ignoreCase = true)
    ) {
        return null
    }

    return "https://github.com${uri.rawPath}"
}

private val gitHubPathSegment = Regex("[A-Za-z0-9._-]+")

private fun String.isGitHubPathSegment(): Boolean =
    matches(gitHubPathSegment) && this != "." && this != ".."
