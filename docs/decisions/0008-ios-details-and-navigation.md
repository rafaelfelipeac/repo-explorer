# ADR 0008: iOS Details and navigation ownership

- Status: Accepted
- Date: 2026-12-02

## Context

Increment 4 makes Search results navigable and loads fresh repository Details. Android and the shared specifications require ID-only navigation, current metadata on each new destination, safe external links, explicit failures, and preserving Search when navigating back. Favorites and offline fallback remain Increment 6.

## Decision

RootView owns a typed `[AppRoute]` path and the Search ViewModel inside a native NavigationStack. Search cards forward a selected numeric ID; the route carries only that ID. Native Back removes the destination. Search remains in the stack with its existing query, results, and scroll view, and is not automatically searched again on return. Its cancellation hook belongs to the root owner rather than the covered Search screen.

Each DetailsDestination owns a main-actor observable DetailsViewModel in SwiftUI State. Its initializer stores the ID and dependency without fetching. A destination task calls `load()` once; the ViewModel owns the request task, and disappearance explicitly cancels it. A SwiftUI task that merely starts a separate task does not automatically own that request. Request identity and weak capture prevent cancelled or discarded destinations from publishing late responses. Reappearance preserves completed/error state; opening a new destination creates a new model and fetches again.

The Sendable `RepositoryDetailsLoading` protocol exposes `load(repositoryID:) async throws -> RepositorySummary`. It returns one repository, never an optional success. Invalid IDs avoid HTTP; 404 becomes the Details not-found state. Responses must contain the requested ID. Retry uses that same ID, permits recoverable failures, and observes rate-limit cooldown. HTTP client failures and not-found do not offer a misleading retry action.

Extend the immutable RepositorySummary with forks, an optional validated URL, and an optional Date. Move it and the renamed RepositoryFailure into Core/Model, now shared by two features. Share the repository DTO and mapper; retain the feature-specific Search envelope. Required metadata stays strict. Unusable links and malformed optional timestamps leave the remaining metadata available.

Introduce a small GitHubClient actor for the two real HTTP consumers. It centralizes headers, query encoding, HTTP/transport error mapping, and cooldown enforcement; feature repositories handle their endpoint and decoding. Primary rate-limit deadlines are associated with the response resource bucket, while secondary/Retry-After cooldowns apply across features. No automatic retries or external dependencies are introduced. Tests inject a session and clock as before.

Details uses `GET /repositories/{id}`, isolated in GitHubRepositoryDetails. A public unauthenticated request was revalidated on 2026-12-02 for ID 189621607 and returned matching github/docs metadata. The endpoint remains absent from the published REST reference; see ADR 0003.

Only HTTPS github.com URLs matching the repository owner/name, with no credentials, query, fragment, or nonstandard port, become actionable. Details shows the canonical URL and invokes SwiftUI's environment openURL action from the user's button press. Rejected opening produces local feedback; acceptance indicates OS handoff, not proof that a page finished loading. The action is not stored as replayable ViewModel state.

Share named layout values, failure messaging, and a cancellable single-deadline UI cooldown component between Search and Details. Keep the existing Android metadata order and native iOS navigation controls. Favorites controls are added only with persistence in Increment 6.

## Alternatives considered

- Passing a whole Search item would couple the destination to a snapshot and bypass its independent fetch.
- Recreating Search on Back would lose its editing and scrolling context.
- Separate overlapping metadata/error models would duplicate validation and mapping already needed by both features.
- A generic networking framework or DI container is unnecessary for two endpoints and constructor-injected dependencies.
- Applying one primary cooldown to every endpoint would incorrectly combine distinct GitHub resource buckets.

## Consequences

The root owns navigation and Search lifetime; each destination owns its Details lifetime. Shared code moves to Core because there are now actual consumers. Details requires internet access until the separately approved favorites increment adds saved snapshots. Navigation restoration here covers Back within the running app; persistent navigation after app termination and deep links are not implemented.

## References

- [Shared API contract](../../specs/api-contracts.md)
- [ID-based Android Details](0003-id-based-repository-details.md)
- [Live iOS Search](0007-ios-live-search.md)
- [NavigationStack](https://developer.apple.com/documentation/swiftui/navigationstack)
- [OpenURLAction](https://developer.apple.com/documentation/swiftui/openurlaction)
- [GitHub rate limits](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api)
