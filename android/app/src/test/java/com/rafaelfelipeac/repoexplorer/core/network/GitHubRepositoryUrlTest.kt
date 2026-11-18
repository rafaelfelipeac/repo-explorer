package com.rafaelfelipeac.repoexplorer.core.network

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class GitHubRepositoryUrlTest {
    @Test
    fun acceptsCanonicalHttpsRepositoryUrls() {
        assertEquals(
            "https://github.com/JetBrains/kotlin",
            validatedRepositoryUrl("HTTPS://GITHUB.COM:443/JetBrains/kotlin", "jetbrains", "Kotlin"),
        )
        assertEquals(
            "https://github.com/example/.github",
            validatedRepositoryUrl("https://github.com/example/.github", "example", ".github"),
        )
    }

    @Test
    fun rejectsUnsafeOrUnrelatedUrls() {
        val invalid = listOf(
            "",
            "http://github.com/JetBrains/kotlin",
            "https://github.com.example.org/JetBrains/kotlin",
            "https://github.com@evil.example/JetBrains/kotlin",
            "https://evil.example@github.com/JetBrains/kotlin",
            "https://github.com:8443/JetBrains/kotlin",
            "https://github.com/JetBrains/kotlin?redirect=https://example.org",
            "https://github.com/JetBrains/kotlin#readme",
            "https://github.com/JetBrains/kotlin/issues",
            "https://github.com/SomeoneElse/kotlin",
            "https://github.com/JetBrains/%2e%2e/kotlin",
            "https://github.com/JetBrains%2Fkotlin",
            "//github.com/JetBrains/kotlin",
            "javascript:alert(1)",
        )
        invalid.forEach { url ->
            assertNull(url, validatedRepositoryUrl(url, "JetBrains", "kotlin"))
        }
        assertNull(validatedRepositoryUrl("https://github.com/owner/..", "owner", ".."))
    }
}
