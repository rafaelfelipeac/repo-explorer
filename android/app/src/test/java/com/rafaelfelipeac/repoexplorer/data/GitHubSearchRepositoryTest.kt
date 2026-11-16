package com.rafaelfelipeac.repoexplorer.data

import com.rafaelfelipeac.repoexplorer.domain.RepositorySummary
import com.rafaelfelipeac.repoexplorer.domain.SearchFailure
import com.rafaelfelipeac.repoexplorer.domain.SearchOutcome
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
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test

class GitHubSearchRepositoryTest {
    @get:Rule
    val server = MockWebServer()

    private val now = Instant.parse("2026-11-15T17:00:00Z")
    private val clock = Clock.fixed(now, ZoneOffset.UTC)
    private val client = OkHttpClient.Builder().retryOnConnectionFailure(false).build()

    @Test
    fun encodesQueryAndMapsTheFirstPage() = runBlocking {
        server.enqueue(
            MockResponse().setBody(
                """
                {
                  "total_count": 2, "incomplete_results": true,
                  "items": [
                    {"id": 1, "name": "toolkit", "full_name": "sample/toolkit", "owner": {"login": "sample"},
                     "description": "A toolkit", "language": "Kotlin", "stargazers_count": 1234,
                     "forks_count": 34, "html_url": "https://github.com/sample/toolkit",
                     "updated_at": "2026-11-14T18:00:00Z", "ignored": true},
                    {"id": 2, "name": "library", "full_name": "sample/library", "owner": {"login": "sample"},
                     "description": null, "stargazers_count": 0, "forks_count": 0,
                     "html_url": "https://example.com/sample/library", "updated_at": "not a date"}
                  ]
                }
                """.trimIndent(),
            ),
        )

        val query = "C++ & toolkit language:Kotlin"
        val outcome = repository().search(query)
        val request = server.takeRequest(1, TimeUnit.SECONDS)

        assertNotNull(request)
        requireNotNull(request)
        assertEquals("GET", request.method)
        assertEquals("/search/repositories", request.requestUrl?.encodedPath)
        assertEquals(query, request.requestUrl?.queryParameter("q"))
        assertEquals("30", request.requestUrl?.queryParameter("per_page"))
        assertEquals("1", request.requestUrl?.queryParameter("page"))
        assertEquals("application/vnd.github+json", request.getHeader("Accept"))
        assertEquals("2026-03-10", request.getHeader("X-GitHub-Api-Version"))
        assertEquals("RepoExplorer-Android", request.getHeader("User-Agent"))
        assertNull(request.getHeader("Authorization"))
        assertEquals(
            SearchOutcome.Found(
                listOf(
                    RepositorySummary(
                        id = 1,
                        name = "toolkit",
                        owner = "sample",
                        description = "A toolkit",
                        language = "Kotlin",
                        stars = 1234,
                        forks = 34,
                        gitHubUrl = "https://github.com/sample/toolkit",
                        updatedAt = Instant.parse("2026-11-14T18:00:00Z"),
                    ),
                    RepositorySummary(2, "library", "sample", null, null, 0, 0, null, null),
                ),
                incomplete = true,
            ),
            outcome,
        )
    }

    @Test
    fun distinguishesAnEmptyPageFromAnInvalidResponse() = runBlocking {
        server.enqueue(MockResponse().setBody("""{"total_count":0,"incomplete_results":false,"items":[]}"""))
        server.enqueue(MockResponse().setBody("""{"total_count":0,"incomplete_results":false}"""))
        server.enqueue(MockResponse().setBody("""{"total_count":0,"incomplete_results":false,"items":{}}"""))
        server.enqueue(MockResponse().setResponseCode(204))
        val repository = repository()

        assertEquals(SearchOutcome.Found(emptyList(), incomplete = false), repository.search("query"))
        repeat(3) {
            assertEquals(SearchOutcome.Failed(SearchFailure.InvalidResponse), repository.search("query"))
        }
    }

    @Test
    fun rejectsInvalidRepositoryFieldsAndDeduplicatesValidIds() = runBlocking {
        val item = """
            {"id":1,"name":"toolkit","full_name":"sample/toolkit","owner":{"login":"sample"},
             "stargazers_count":2,"forks_count":5,"html_url":"https://github.com/sample/toolkit"}
        """.trimIndent()
        server.enqueue(
            MockResponse().setBody("""{"total_count":2,"incomplete_results":false,"items":[$item,$item]}"""),
        )
        val invalidItems = listOf(
            item.replace("\"stargazers_count\":2", "\"stargazers_count\":-2"),
            item.replace("\"forks_count\":5", "\"forks_count\":-1"),
            item.replace("\"full_name\":\"sample/toolkit\"", "\"full_name\":\"other/toolkit\""),
            item.replace(",\"html_url\":\"https://github.com/sample/toolkit\"", ""),
        )
        invalidItems.forEach { invalidItem ->
            server.enqueue(
                MockResponse().setBody("""{"total_count":1,"incomplete_results":false,"items":[$invalidItem]}"""),
            )
        }
        val repository = repository()

        assertEquals(
            SearchOutcome.Found(
                listOf(RepositorySummary(1, "toolkit", "sample", null, null, 2, 5, "https://github.com/sample/toolkit", null)),
                incomplete = false,
            ),
            repository.search("query"),
        )
        repeat(invalidItems.size) {
            assertEquals(SearchOutcome.Failed(SearchFailure.InvalidResponse), repository.search("query"))
        }
    }

    @Test
    fun respectsPrimaryResetAndSecondaryRetryHints() = runBlocking {
        val retryAt = now.plusSeconds(90)
        server.enqueue(
            MockResponse().setResponseCode(403)
                .addHeader("X-RateLimit-Remaining", "0")
                .addHeader("X-RateLimit-Reset", retryAt.epochSecond)
                .addHeader("Retry-After", "30"),
        )
        server.enqueue(MockResponse().setResponseCode(429).addHeader("Retry-After", "30"))
        server.enqueue(
            MockResponse().setResponseCode(403)
                .setBody("""{"message":"You have exceeded a secondary rate limit."}"""),
        )
        val repository = repository()

        assertEquals(SearchOutcome.Failed(SearchFailure.RateLimited(retryAt)), repository.search("query"))
        assertEquals(SearchOutcome.Failed(SearchFailure.RateLimited(now.plusSeconds(30))), repository.search("query"))
        assertEquals(SearchOutcome.Failed(SearchFailure.RateLimited(null)), repository.search("query"))
    }

    @Test
    fun mapsOtherHttpErrorsWithoutTreatingAPlain403AsARateLimit() = runBlocking {
        val codes = listOf(403, 422, 503)
        codes.forEach { server.enqueue(MockResponse().setResponseCode(it).setBody("""{"message":"Unavailable"}""")) }
        val repository = repository()

        codes.forEach { code ->
            assertEquals(SearchOutcome.Failed(SearchFailure.Http(code)), repository.search("query"))
        }
    }

    @Test
    fun distinguishesConnectionFailuresAndTimeouts() = runBlocking {
        val disconnectedClient = client.newBuilder().addInterceptor { throw IOException("No connection") }.build()
        server.enqueue(MockResponse().setSocketPolicy(SocketPolicy.NO_RESPONSE))
        val slowClient = client.newBuilder().readTimeout(200, TimeUnit.MILLISECONDS).build()

        assertEquals(
            SearchOutcome.Failed(SearchFailure.Connectivity),
            repository(disconnectedClient).search("query"),
        )
        assertEquals(SearchOutcome.Failed(SearchFailure.Timeout), repository(slowClient).search("query"))
    }

    private fun repository(httpClient: OkHttpClient = client) =
        GitHubSearchRepository(githubSearchApi(server.url("/"), httpClient), clock)
}
