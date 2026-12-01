# iOS Architecture

The iOS application is implemented one approved increment at a time. Increment 2 introduces the first feature: Search with local sample data. See [ADR 0005](../decisions/0005-ios-foundation.md) for foundation choices and [ADR 0006](../decisions/0006-ios-sample-search.md) for the Search contract and ownership decisions.

## Project and startup

The conventional `ios/RepoExplorer.xcodeproj` contains one application target, `RepoExplorerTests` for Swift Testing, and `RepoExplorerUITests` for XCTest UI automation. Its shared `RepoExplorer` scheme defines build, run, test, profile, analyze, and archive actions. Debug and Release use Swift 6 language mode with explicit actor isolation and an iOS 18.0 deployment target. The app is iPhone-only initially.

`RepoExplorerApp` is the `@main` SwiftUI entry point. It creates the search repository once through `SearchComposition` and passes it into `RootView` inside its `WindowGroup`. The root retains an `@Observable`, `@MainActor` `SearchViewModel` using `@State`. The ViewModel initializer stores its dependency and starts no work; only explicit submission starts a search.

`App/` is the composition root. Concrete dependencies are constructed there and injected through initializers; there is no DI framework or service locator. Resources live in `Resources/`, with user-facing copy in `Localizable.xcstrings`. Search uses a clearly labeled fictional catalog, and the release app makes no network requests yet.

## Feature boundaries

Search is grouped under `Features/Search` with presentation, domain, and data folders. As later features arrive, introduce `Features/Details`, `Features/Favorites`, and `Features/Settings` with only the folders each uses. `Core` is reserved for genuinely shared code. These are logical boundaries inside one app target, not separate modules or Swift packages.

- **Presentation:** SwiftUI views, routes, observable ViewModels, and feature UI state.
- **Domain:** value-oriented models, application rules, failure vocabulary, repository protocols, and justified use cases.
- **Data:** URLSession/Codable requests and responses, mappers, SwiftData models, and repository implementations.

Domain types do not depend on SwiftUI, networking DTOs, or SwiftData. Add protocols at meaningful substitution boundaries and use cases where they express actual rules. A ViewModel may call a repository directly. Avoid protocol-per-type and layers that only forward calls.

## State and ownership direction

Views own local visual state such as keyboard focus. `RootView` retains the Search ViewModel using SwiftUI-managed state, while `SearchScreen` receives a state value and explicitly main-actor-isolated action callbacks. The ViewModel exposes externally read-only `SearchUiState` and handles `editQuery`, `submit`, and `retry` methods. There is no action enum for these three interactions.

The query draft and submitted query are separate: every loading/results/empty/failure case carries the submitted query. Editing does not relabel existing results or change a pending request. Blank submissions report field validation without disturbing active/results state. Duplicate submissions of the same normalized query are ignored only while that query is loading; completed queries can be refreshed.

`RepositorySearch` is a `Sendable` substitution boundary with `search(query:) async throws -> [RepositorySummary]`. Success returns summaries; an empty array means no results. Typed application failure values become visible error state, unexpected errors are mapped safely, and cancellation returns to idle without error feedback. Networking error mapping and pagination metadata are deferred to their increments.

The ViewModel owns the active `Task`, cancels it when superseded or explicitly stopped, and checks cancellation plus request identity before committing a response. Tasks weakly capture the model across suspension so work cannot retain a discarded feature owner. Search methods return a discardable task handle so callers can await completion without exposing mutable state. Root disappearance cancels in-flight work; navigation-specific retention will be reviewed when Details arrives.

Search presentation state must remain alive while Details is pushed, preserving the query and results. Details owns destination-specific presentation state. App-scoped repositories or stores supply shared favorites and preferences, rather than copying their committed state into unrelated sources of truth. Navigation/scroll restoration is validated when those features are implemented.

An observable Swift class is not an Android lifecycle ViewModel. Its name and `@Observable` annotation do not retain it or provide a coroutine scope. SwiftUI view identity, reference ownership, and task lifetime must be designed explicitly. Use structured concurrency where appropriate, cancel unnecessary work, and prevent superseded results from replacing current state. Observation supplies change tracking; actor isolation supplies concurrency protection. Neither is persistence across application restarts.

Actor isolation, `Sendable`, ARC, value/reference semantics, and cancellation are reviewed as the relevant code arrives. Native patterns take precedence over mechanically duplicating Android MVI.

## Validation

Swift Testing exercises Search input validation, state transitions, retry against the submitted query, duplicate suppression, refresh, cancellation, late success/failure responses, and model lifetime using a continuation-controlled fake. No wall-clock delays determine those test outcomes. Sample-catalog tests use zero latency and verify matching, empty results, and optional metadata. XCTest covers button/keyboard submission, validation, empty results, failure/retry, absent metadata, and portrait/landscape layout.

For UI recovery automation, the Debug composition root recognizes `--ui-test-search-retry` and injects a repository that fails once, then succeeds. It is excluded from Release and adds no scenario controls or magic keywords to the product interface. Previews also cover initial, results, and failure layouts. Each later increment adds tests for its own behavior and failures. See the [setup guide](../development/ios-setup.md) for reproducible commands and the [CI guide](../development/ci-cd.md) for automation.
