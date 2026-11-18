package com.rafaelfelipeac.repoexplorer.features.details.data

import com.rafaelfelipeac.repoexplorer.core.model.RepositoryFailure
import com.rafaelfelipeac.repoexplorer.core.network.githubRetrofit
import com.rafaelfelipeac.repoexplorer.features.details.domain.RepositoryDetailsOutcome
import java.io.IOException
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.runBlocking
import okhttp3.OkHttpClient
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import okhttp3.mockwebserver.SocketPolicy
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test

class GitHubRepositoryDetailsTest {
    @get:Rule
    val server = MockWebServer()
    private val now = Instant.parse("2026-11-18T12:00:00Z")
    private val clock = Clock.fixed(now, ZoneOffset.UTC)
    private val client = OkHttpClient.Builder().retryOnConnectionFailure(false).build()

    @Test
    fun requestsByIdAndMapsMetadataWithoutAuthentication() = runBlocking {
        server.enqueue(MockResponse().setBody(body))
        val result = repository().load(42) as RepositoryDetailsOutcome.Found
        assertEquals(42L, result.repository.id)
        assertEquals("Fresh repository details", result.repository.description)
        assertNull(result.repository.language)
        assertEquals("https://github.com/sample/library", result.repository.gitHubUrl)
        val request = requireNotNull(server.takeRequest(1, TimeUnit.SECONDS))
        assertEquals("/repositories/42", request.path)
        assertEquals("GET", request.method)
        assertEquals("application/vnd.github+json", request.getHeader("Accept"))
        assertEquals("2026-03-10", request.getHeader("X-GitHub-Api-Version"))
        assertNull(request.getHeader("Authorization"))
    }

    @Test
    fun rejectsMismatchedIdsAndMalformedRequiredMetadata() = runBlocking {
        val bodies = listOf(
            body.replace("\"id\":42", "\"id\":43"),
            body.replace("\"full_name\":\"sample/library\"", "\"full_name\":\"wrong/library\""),
            "{}",
        )
        for (item in bodies) {
            server.enqueue(MockResponse().setBody(item))
            assertEquals(RepositoryDetailsOutcome.Failed(RepositoryFailure.InvalidResponse), repository().load(42))
        }
        server.enqueue(MockResponse().setResponseCode(204))
        assertEquals(RepositoryDetailsOutcome.Failed(RepositoryFailure.InvalidResponse), repository().load(42))
    }

    @Test
    fun mapsNotFoundAndRateLimitResponses() = runBlocking {
        server.enqueue(MockResponse().setResponseCode(404))
        server.enqueue(MockResponse().setResponseCode(429).addHeader("Retry-After", "30"))
        assertEquals(RepositoryDetailsOutcome.Failed(RepositoryFailure.Http(404)), repository().load(42))
        assertEquals(
            RepositoryDetailsOutcome.Failed(RepositoryFailure.RateLimited(now.plusSeconds(30))),
            repository().load(42),
        )
    }

    @Test
    fun distinguishesConnectionFailureAndTimeout() = runBlocking {
        val disconnected = client.newBuilder().addInterceptor { throw IOException("offline") }.build()
        assertEquals(RepositoryDetailsOutcome.Failed(RepositoryFailure.Connectivity), repository(disconnected).load(42))
        server.enqueue(MockResponse().setSocketPolicy(SocketPolicy.NO_RESPONSE))
        val slow = client.newBuilder().readTimeout(100, TimeUnit.MILLISECONDS).build()
        assertEquals(RepositoryDetailsOutcome.Failed(RepositoryFailure.Timeout), repository(slow).load(42))
    }

    private fun repository(httpClient: OkHttpClient = client) =
        GitHubRepositoryDetails(githubRetrofit(server.url("/"), httpClient).create(GitHubDetailsApi::class.java), clock)

    private val body = """
        {"id":42,"name":"library","full_name":"sample/library","owner":{"login":"sample"},
         "description":"Fresh repository details","language":null,"stargazers_count":12,"forks_count":3,
         "html_url":"https://github.com/sample/library","updated_at":"2026-11-18T12:00:00Z"}
    """.trimIndent()
}
