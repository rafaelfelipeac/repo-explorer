# ADR 0005: iOS Foundation and Feature Ownership

- Status: Accepted
- Date: 2026-12-01

## Context

Android is the reviewed Repo Explorer behavior reference. The independent iOS app introduces native project structure, state ownership, concurrency, and lifecycle conventions from an Android developer's perspective. Small, discussed increments keep those decisions reviewable. A reproducible simulator foundation is needed before feature development.

## Decision

Keep iOS beside Android in the existing repository. Commit a conventional Xcode project directly, with one iPhone app target, separate Swift Testing and XCTest UI-test targets, and one shared `RepoExplorer` scheme. Use the bundle identifier `com.rafaelfelipeac.repoexplorer` and iOS 18.0 deployment target.

Pin Xcode 27.0 (`27A266a`), its bundled Swift 6.4 compiler, Swift 6 language mode, and the bundled `swift-format` configured for four-space indentation. Use explicit actor isolation, including `@MainActor` for presentation types; do not implicitly isolate the entire app module to the main actor. Local validation requires a compatible macOS host; the initial verified host is macOS 26.7. CI selects the exact Xcode installation on the `xcode-27` runner and verifies its version/build.

The primary simulator is iPhone 17 on iOS 27.0. iPhone 16 on iOS 18.3.1 provides an additional local compatibility check. Simulator builds require no development team, signing credentials, API token, or external package. CI builds Debug and Release, runs the shared scheme's tests, checks formatting, and retains reports for seven days. Physical-device signing and distribution are deferred.

Use lightweight feature-first presentation/domain/data boundaries inside the app target. Construct actual dependencies at the app composition root and inject them through initializers. Local visual state belongs to views; feature state belongs to explicitly owned observable ViewModels; persisted shared data belongs to repositories/stores. Observation does not supply lifecycle retention or cancellation. Add abstractions only when behavior or test substitution warrants them.

Increment 1 contains a static SwiftUI welcome screen, native system appearance and Dynamic Type, English String Catalog, shared scheme, test targets, CI, and contributor documentation. The unit-test target is ready for feature behavior; a UI smoke test checks launch and rotation now. Search, networking, persistence, feature ViewModels, and later increments require separate discussion and authorization.

## Consequences

The project is easy to inspect in Xcode and compares naturally with Android without adding shared runtime code. Native lifecycle and ownership differences remain visible. One target keeps setup small, while logical boundaries allow later extraction if justified. Xcode and simulator upgrades require deliberate changes to both documentation and CI. The minimum deployment target is not a promise that every supported runtime has been exercised.

## Alternatives considered

- Separate Git repositories: already rejected by ADR 0001; shared specifications and comparison stay together.
- Framework/package per layer or feature: unnecessary compilation boundaries for the current app.
- Project generators or a DI framework: introduce tooling before a demonstrated need.
- Complete feature scaffolding up front: conflicts with the agreed incremental development process.
- Earlier iOS support or requiring the newest OS: iOS 18.0 provides a modern learning scope without tying app installation to the current SDK version.
