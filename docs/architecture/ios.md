# iOS Architecture

The iOS application is implemented one approved increment at a time. Increment 1 is a static SwiftUI app shell, not an implementation of the later feature architecture. See [ADR 0005](../decisions/0005-ios-foundation.md) for the accepted foundation choices.

## Project and startup

The conventional `ios/RepoExplorer.xcodeproj` contains one application target, `RepoExplorerTests` for Swift Testing, and `RepoExplorerUITests` for XCTest UI automation. Its shared `RepoExplorer` scheme defines build, run, test, profile, analyze, and archive actions. Debug and Release use Swift 6 language mode with explicit actor isolation and an iOS 18.0 deployment target. The app is iPhone-only initially.

`RepoExplorerApp` is the `@main` SwiftUI entry point. Its `WindowGroup` installs `RootView`, which displays localized, scalable content in a scroll view and follows system appearance. Both UI types are explicitly `@MainActor`. The root has no mutable state or ViewModel because the initial screen has no behavior requiring them.

`App/` owns startup and will become the composition root when actual dependencies exist. Concrete dependencies are constructed there and injected through initializers; there is no DI framework or service locator. Resources live in `Resources/`, with user-facing copy in `Localizable.xcstrings`.

## Feature boundaries

As features arrive, source is grouped under `Features/Search`, `Features/Details`, `Features/Favorites`, and `Features/Settings`. Within each feature, introduce only the presentation, domain, and data folders it uses. `Core` is reserved for genuinely shared code. These are logical boundaries inside one app target, not separate modules or Swift packages.

- **Presentation:** SwiftUI views, routes, observable ViewModels, and feature UI state.
- **Domain:** value-oriented models, application rules, failure vocabulary, repository protocols, and justified use cases.
- **Data:** URLSession/Codable requests and responses, mappers, SwiftData models, and repository implementations.

Domain types do not depend on SwiftUI, networking DTOs, or SwiftData. Add protocols at meaningful substitution boundaries and use cases where they express actual rules. A ViewModel may call a repository directly. Avoid protocol-per-type and layers that only forward calls.

## State and ownership direction

Views own local visual state with `@State`. A feature owner will retain an `@Observable`, `@MainActor` ViewModel using SwiftUI-managed state, while child views receive that model or explicit values and callbacks. Feature state is externally read-only; actions coordinate repository calls and state changes.

Search presentation state must remain alive while Details is pushed, preserving the query and results. Details owns destination-specific presentation state. App-scoped repositories or stores supply shared favorites and preferences, rather than copying their committed state into unrelated sources of truth. Navigation/scroll restoration is validated when those features are implemented.

An observable Swift class is not an Android lifecycle ViewModel. Its name and `@Observable` annotation do not retain it or provide a coroutine scope. SwiftUI view identity, reference ownership, and task lifetime must be designed explicitly. Use structured concurrency where appropriate, cancel unnecessary work, and prevent superseded results from replacing current state. Observation supplies change tracking; actor isolation supplies concurrency protection. Neither is persistence across application restarts.

Actor isolation, `Sendable`, ARC, value/reference semantics, and cancellation are reviewed as the relevant code arrives. Native patterns take precedence over mechanically duplicating Android MVI.

## Validation

The foundation uses an XCTest UI launch/rotation test, native accessibility semantics, a String Catalog, and `swift-format`. The Swift Testing target is buildable and intentionally has no unit assertions until meaningful feature behavior exists. Each later increment adds tests for its own state transitions, repository behavior, and failures. See the [setup guide](../development/ios-setup.md) for reproducible commands and the [CI guide](../development/ci-cd.md) for automation.
