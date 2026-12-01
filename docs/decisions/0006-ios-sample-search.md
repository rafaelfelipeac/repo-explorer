# ADR 0006: iOS Search State and Sample Data

- Status: Accepted
- Date: 2026-12-01

## Context

The first iOS feature needs working query submission and explicit UI states before networking is introduced. Android provides both the behavioral and visual reference. The feature should demonstrate Swift value types, associated-value enums, Observation, constructor injection, cancellation, and meaningful asynchronous testing without adding later product features.

## Decision

Keep Search in one app target, with feature-owned presentation/domain/data folders. `RepositorySummary` is an immutable, identifiable, Sendable value containing only the metadata Search currently displays. `RepositorySearch` is a Sendable protocol whose `search(query:) async throws` function returns summaries; an empty array represents no matches. Failure values are independent of HTTP and decoding until real networking is introduced.

`SearchViewModel` is an explicitly main-actor-isolated observable class with externally read-only UI state. A mutable draft is separate from the submitted query carried by loading/results/empty/failure states. Editing clears field validation without submitting. Blank submissions do not call the repository or cancel existing work. Identical in-flight queries are deduplicated after trimming; completed queries may be submitted again. Retry uses the failed submitted query even if the draft has changed.

The ViewModel owns and cancels its task. Cancellation and request identity are checked before publishing results, including when a dependency ignores cancellation. Work weakly captures the ViewModel across suspension; explicit stopping and deinitialization cancel the active task. Cancellation is not an error state. Search methods expose discardable completion handles for awaiting operations, while the view only sends actions and renders state.

The app composition root constructs the repository and passes it into a root that retains the ViewModel using SwiftUI `@State`. Search uses explicit `editQuery`, `submit`, and `retry` methods instead of an action enum. SwiftUI callbacks are explicitly main-actor-isolated and Sendable. The screen follows Android's scrolling query controls, status heading, card spacing, and metadata order, with native iOS typography, input, keyboard behavior, and accessibility.

The running app uses fictional local repositories and labels them as samples. Matching is case-insensitive across name, owner, description, and language. A 300 ms sample-only asynchronous delay exposes loading; sample repository tests use zero latency. Previews supply state fixtures. Debug UI automation may inject a failure-then-success repository via the composition root; Release excludes that scenario injection. No failure controls or reserved queries appear in the product interface.

Swift Testing uses a continuation-controlled fake to cover state transitions, validation, duplicate submissions, retry, refresh, cancellation, late responses, and ownership. XCTest covers primary search interactions and rotation. Real requests, DTO mapping, pagination, sorting/filtering, Details, favorites, and settings remain separate increments.

## Consequences

State transitions are testable independently of SwiftUI. The repository implementation can be replaced with URLSession in Increment 3 while keeping presentation behavior. The current return value intentionally omits pagination and transport metadata; the contract can evolve when those behaviors are introduced. Keeping the query draft separate avoids misleading result headings and incorrect retries. The sample app remains useful offline and does not imply that fictional examples are current GitHub results.

## Alternatives considered

- Hardcoded results inside the screen: prevents meaningful dependency substitution and request-state tests.
- Mirroring Android's outcome and action types mechanically: adds types without a demonstrated need for this increment.
- Building networking first: combines transport failures with the first state/ownership feature before either can be reviewed independently.
- Timing-based state tests: make races dependent on scheduling rather than explicitly controlled completion order.
