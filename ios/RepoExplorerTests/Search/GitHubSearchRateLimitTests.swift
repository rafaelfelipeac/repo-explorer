import Foundation
import Testing

@testable import RepoExplorer

@Suite("GitHub rate limits", .timeLimit(.minutes(1)))
struct GitHubSearchRateLimitTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test(arguments: [
        "seconds", "date", "reset", "both", "body", "429", "invalid", "past", "infinity",
    ])
    func usesServerDeadlinesOrAOneMinuteFallback(scenario: String) async throws {
        var headers: [String: String] = [:]
        var status = 403
        var message = "Forbidden"
        var expectedDelay: TimeInterval = 60
        switch scenario {
        case "seconds":
            headers["Retry-After"] = "90"
            expectedDelay = 90
        case "date":
            headers["Retry-After"] = "Fri, 15 Jan 2027 08:02:00 GMT"
            expectedDelay = 120
        case "reset", "both":
            headers["X-RateLimit-Remaining"] = "0"
            headers["X-RateLimit-Reset"] = String(Int(now.timeIntervalSince1970) + 180)
            if scenario == "both" { headers["Retry-After"] = "90" }
            expectedDelay = 180
        case "body": message = "You have exceeded a secondary rate limit."
        case "429": status = 429
        case "invalid": headers["Retry-After"] = "invalid"
        case "past": headers["Retry-After"] = "Fri, 01 Jan 2021 00:00:00 GMT"
        case "infinity": headers["Retry-After"] = "inf"
        default: break
        }
        let data = try JSONSerialization.data(withJSONObject: ["message": message])
        let response = try #require(
            HTTPURLResponse(
                url: URL(string: "https://api.github.com/search/repositories")!,
                statusCode: status, httpVersion: nil, headerFields: headers
            ))
        #expect(
            GitHubSearchHTTPFailure.map(response, data: data, now: now)
                == .rateLimited(retryAt: now.addingTimeInterval(expectedDelay)))
    }

    @Test
    func doesNotUseResetWhenThePrimaryQuotaIsNotExhausted() throws {
        let response = try #require(
            HTTPURLResponse(
                url: URL(string: "https://api.github.com")!, statusCode: 429, httpVersion: nil,
                headerFields: ["X-RateLimit-Remaining": "4", "X-RateLimit-Reset": "1800000500"]
            ))
        #expect(
            GitHubSearchHTTPFailure.map(response, data: Data(), now: now)
                == .rateLimited(retryAt: now.addingTimeInterval(60)))
    }

    @Test
    func blocksAllSearchesDuringCooldownAndAllowsAnExplicitRetryAtTheDeadline() async throws {
        let clock = TestDateClock(now)
        let body = try SearchJSON.response()
        let network = StubSearchNetwork { request in
            if request.url?.query?.contains("first") == true {
                return .http(429, headers: ["Retry-After": "90"], data: Data())
            }
            return .http(200, data: body)
        }
        let repository = GitHubSearchRepository(
            session: network.session, baseURL: network.baseURL, now: { clock.date }
        )
        let failure = SearchFailure.rateLimited(retryAt: now.addingTimeInterval(90))
        await #expect(throws: failure) { try await repository.search(query: "first") }
        await #expect(throws: failure) { try await repository.search(query: "different") }
        #expect(network.state.requests.count == 1)
        clock.advance(90)
        let result = try await repository.search(query: "different")
        #expect(result.repositories.count == 1)
        #expect(network.state.requests.count == 2)
    }
}

// The lock makes clock advancement safe while the repository runs on its own actor.
private final class TestDateClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date
    init(_ value: Date) { self.value = value }
    var date: Date { lock.withLock { value } }
    func advance(_ seconds: TimeInterval) { lock.withLock { value.addTimeInterval(seconds) } }
}
