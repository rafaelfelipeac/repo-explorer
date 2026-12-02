# iOS Architecture

The iOS application is implemented one approved increment at a time. Increment 3 connects Search to GitHub after Increment 2 established its state and ownership with sample data. See [ADR 0005](../decisions/0005-ios-foundation.md) for foundation choices and [ADR 0006](../decisions/0006-ios-sample-search.md) for the initial Search contract and ownership decisions. [ADR 0007](../decisions/0007-ios-live-search.md) records the live-search contract evolution and networking decisions.

## Project and startup

The conventional `ios/RepoExplorer.xcodeproj` contains one application target, `RepoExplorerTests` for Swift Testing, and `RepoExplorerUITests` for XCTest UI automation. Its shared `RepoExplorer` scheme defines build, run, test, profile, analyze, and archive actions. Debug and Release use Swift 6 language mode with explicit actor isolation and an iOS 18.0 deployment target. The app is iPhone-only initially.

`RepoExplorerApp` is the `@main` SwiftUI entry point. It creates the search repository once through `SearchComposition` and passes it into `RootView` inside its `WindowGroup`. The root retains an `@Observable`, `@MainActor` `SearchViewModel` using `@State`. The ViewModel initializer stores its dependency and starts no work; only explicit submission starts a search.

`App/` is the composition root. Concrete dependencies are constructed there and injected through initializers; there is no DI framework or service locator. Resources live in `Resources/`, with user-facing copy in `Localizable.xcstrings`. Normal Debug and Release runs use `GitHubSearchRepository`, constructed with an ephemeral URLSession, no URL cache, a 30-second request timeout, and a 60-second resource timeout. Fictional samples remain available to previews and explicitly injected tests.

## Feature boundaries

Search is grouped under `Features/Search` with presentation, domain, and data folders. As later features arrive, introduce `Features/Details`, `Features/Favorites`, and `Features/Settings` with only the folders each uses. `Core` is reserved for genuinely shared code. These are logical boundaries inside one app target, not separate modules or Swift packages.

- **Presentation:** SwiftUI views, routes, observable ViewModels, and feature UI state.
- **Domain:** value-oriented models, application rules, failure vocabulary, repository protocols, and justified use cases.
- **Data:** URLSession/Codable requests and responses, mappers, SwiftData models, and repository implementations.

Domain types do not depend on SwiftUI, networking DTOs, or SwiftData. Add protocols at meaningful substitution boundaries and use cases where they express actual rules. A ViewModel may call a repository directly. Avoid protocol-per-type and layers that only forward calls.

## State and ownership direction

Views own local visual state such as keyboard focus. `RootView` retains the Search ViewModel using SwiftUI-managed state, while `SearchScreen` receives a state value, a query Binding, and explicitly main-actor-isolated action callbacks. The root creates the Binding with a getter that reads the ViewModel’s current query and a setter that calls `editQuery`; reading a captured screen-state snapshot can lose rapid TextField edits. The Binding owns no separate query storage. The ViewModel exposes externally read-only `SearchUiState` and handles `editQuery`, `submit`, and `retry` methods. There is no action enum for these three interactions.

The query draft and submitted query are separate: every loading/results/empty/failure case carries the submitted query. Editing does not relabel existing results or change a pending request. Blank submissions report field validation without disturbing active/results state. Duplicate submissions of the same normalized query are ignored only while that query is loading; completed queries can be refreshed.

`RepositorySearch` is a `Sendable` substitution boundary with `search(query:) async throws -> SearchResult`. The result contains summaries and an `incomplete` flag. Both results and empty presentation states preserve that flag; an empty partial response does not claim there are no matches. Pagination metadata is deferred to Increment 5.

`GitHubSearchRepository` is an actor. Its URLSession work suspends asynchronously, and decoding/mapping runs outside the main actor. The actor protects a shared retry deadline across concurrent calls. Reentrancy means another search may enter during an HTTP suspension; observing a later rate-limit response never shortens a known cooldown. Requests use URLComponents/query items, preserve literal plus signs, send the shared API-version/media headers and `RepoExplorer-iOS` user agent, and request page 1 with 30 items.

Decodable DTOs stay inside Data. Required metadata is decoded and validated without invented defaults; unknown fields are ignored and optional blank metadata is omitted. The first-page mapper preserves response order while deduplicating IDs. Full name, fork count, and the web URL field are decoded according to the shared contract, but remain outside the current summary UI; link validation and richer domain metadata arrive with Details.

HTTP statuses and transport failures become distinct `SearchFailure` values. A plain 403 remains an HTTP error; rate-limit headers/body or 429 produce a deadline. The mapper respects Retry-After and exhausted-primary-quota reset headers, uses the later valid deadline, and falls back to one minute when no future time is usable. The repository rejects every query locally during cooldown, with no automatic retries. The UI disables Search/Retry until the deadline. A SwiftUI `.task(id:)` refreshes local time once at that deadline and is cancelled when the deadline changes or the view disappears; keyboard submission observes the same restriction. The screen keeps a stable view hierarchy across state changes so entering cooldown does not replace the query field. The clock is injectable for deterministic tests. Cancellation, including URLSession's cancelled error, stays cancellation rather than user-visible failure.

The ViewModel owns the active `Task`, cancels it when superseded or explicitly stopped, and checks cancellation plus request identity before committing a response. Tasks weakly capture the model across suspension so work cannot retain a discarded feature owner. Search methods return a discardable task handle so callers can await completion without exposing mutable state. Root disappearance cancels in-flight work; navigation-specific retention will be reviewed when Details arrives.

Search presentation state must remain alive while Details is pushed, preserving the query and results. Details owns destination-specific presentation state. App-scoped repositories or stores supply shared favorites and preferences, rather than copying their committed state into unrelated sources of truth. Navigation/scroll restoration is validated when those features are implemented.

An observable Swift class is not an Android lifecycle ViewModel. Its name and `@Observable` annotation do not retain it or provide a coroutine scope. SwiftUI view identity, reference ownership, and task lifetime must be designed explicitly. Use structured concurrency where appropriate, cancel unnecessary work, and prevent superseded results from replacing current state. Observation supplies change tracking; actor isolation supplies concurrency protection. Neither is persistence across application restarts.

Actor isolation, `Sendable`, ARC, value/reference semantics, and cancellation are reviewed as the relevant code arrives. Native patterns take precedence over mechanically duplicating Android MVI.

## Validation

Swift Testing exercises Search input validation, state transitions, retry against the submitted query, duplicate suppression, refresh, cancellation, late success/failure responses, and model lifetime using a continuation-controlled fake. No wall-clock delays determine those test outcomes. Sample-catalog tests use zero latency and verify matching, empty results, and optional metadata. URLSession integration tests use per-session URLProtocol fixtures with unique hosts to verify encoded requests, headers, DTO mapping, malformed responses, transport/HTTP errors, cooldown enforcement, and cancellation reaching the underlying request. XCTest covers button/keyboard submission, validation, empty results, failure/retry, incomplete results, rate-limit controls, absent metadata, and portrait/landscape layout.

The Debug composition root recognizes `--ui-test-search-sample`, `--ui-test-search-retry`, `--ui-test-search-incomplete`, `--ui-test-search-rate-limit`, and `--ui-test-search-rate-limit-expiry` for controlled UI scenarios. All UI tests explicitly select a fixture, keeping automation offline. Release excludes these composition branches and always uses GitHub. Tests add no scenario controls or magic keywords to the product interface. Previews also cover initial, results, and failure layouts. Each later increment adds tests for its own behavior and failures. See the [setup guide](../development/ios-setup.md) for reproducible commands and the [CI guide](../development/ci-cd.md) for automation.
