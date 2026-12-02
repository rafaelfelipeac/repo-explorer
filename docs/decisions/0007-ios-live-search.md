# ADR 0007: iOS live first-page search

- Status: Accepted
- Date: 2026-12-01

## Context

Increment 2 established Search presentation, ownership, and cancellation with sample data. Increment 3 replaces normal app composition with real GitHub search, using Android and the shared API contract as references. The initial array-only domain return type cannot preserve GitHub's incomplete-results flag, which matters before pagination is implemented.

## Decision

Use Foundation URLSession and Decodable without external networking dependencies. Inject a configured ephemeral session into `GitHubSearchRepository` through the app composition root. The repository is an actor so shared rate-limit state is protected and response decoding does not execute on the main actor. HTTP and DTO details remain in Data.

Evolve `RepositorySearch.search(query:)` to return `SearchResult`, containing repository summaries and an incomplete flag. Keep async throwing semantics: empty successful responses remain distinct from failure, and cancellation propagates. Display incomplete notices for nonempty and empty partial responses. Add no pagination contract until Increment 5.

Request the first page with 30 results, GitHub's default best-match order, the shared API version and media type, and a stable iOS user agent. Build query parameters with URLComponents, encoding literal plus signs so queries such as C++ are preserved. No authentication or API token is introduced.

Decode required wire fields without fallback values, validate IDs/names/owner/full-name consistency and nonnegative counts, tolerate optional metadata and unknown fields, and deduplicate IDs while preserving order. Fields needed by later Details are decoded where required by the API contract, but no external-link behavior is added here.

Map connectivity, timeout, invalid response, HTTP status, rate-limit, and unexpected failures into safe domain values. Detect rate limits separately from ordinary permission failures. Honor Retry-After and exhausted-primary-quota reset times, use the later valid future deadline, and otherwise wait at least a minute. Share cooldown across queries, never shorten a known deadline, and send no automatic retry. An injected clock makes cooldown enforcement testable.

Preserve the ViewModel's task ownership, weak capture across suspension, duplicate suppression, submitted-query retry, and stale-response guards. Construct the query Binding in RootView so its getter reads the current ViewModel value and its setter calls `editQuery`. This avoids rapid TextField edits reading a captured screen-state snapshot; SearchScreen owns no duplicate query state. A rate-limit deadline disables both Search and Retry. A SwiftUI `.task(id:)` sleeps until the deadline and refreshes local presentation time; SwiftUI cancels it when the deadline changes or the view disappears. The view hierarchy stays stable across rate-limit transitions, preserving the query field. Keyboard submission is also guarded, and repository enforcement remains authoritative.

Keep UI tests offline through Debug-only fixture composition. Test the real URLSession path with isolated URLProtocol fixtures, including request encoding, headers, response validation, failure mapping, cancellation, and cooldown. A separate manual smoke check validates the external GitHub integration. No live API calls are required by CI.

## Alternatives considered

- Keeping an array-only return type would discard the incomplete-results flag, violating the shared behavior for partial responses.
- Adding a networking package or a generic transport abstraction is unnecessary for one endpoint; URLSession injection and URLProtocol fixtures provide the required substitution boundary.
- Putting cooldown only in the view would allow other callers or keyboard actions to bypass it. The repository enforces it and presentation reflects the deadline.
- A repeating timer would add ongoing work for a single known deadline. An explicit TimelineView schedule did not reliably initialize and refresh the controls in simulator validation; a single view-scoped task makes the update and cancellation behavior explicit.

## Consequences

The screen follows the existing Android structure while showing real repositories and actionable failures. Swift's actor protects shared mutable networking state; it is not a replacement for the presentation model's main-actor isolation. Decodable DTOs serve the role of Android serialization models, and the repository maps them to platform-owned domain values.

The accepted return type evolves because a concrete API requirement needs metadata now. Existing sample and controlled repositories adopt the same contract. Details, pagination, sorting, filtering, persistence, and preferences remain separately approved increments. Cooldown is process-local and is not persisted across app restarts.

## References

- [Shared API contract](../../specs/api-contracts.md)
- [Initial Search ownership decision](0006-ios-sample-search.md)
- [GitHub repository search](https://docs.github.com/en/rest/search/search#search-repositories)
- [GitHub rate-limit handling](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api#exceeding-the-rate-limit)
- [URLSession async requests](https://developer.apple.com/documentation/foundation/urlsession/data(for:delegate:))
