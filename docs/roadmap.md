# Repo Explorer Roadmap

Repo Explorer is built in small, reviewable increments. Android provides the behavior reference; iOS follows the same product requirements while introducing native concepts through working features.

## Current baseline

- **Android:** repository search, pagination, sorting, language filtering, ID-based details, offline favorites, and persisted theme settings are implemented.
- **iOS:** Increments 1–7 are implemented and reviewed. Search adds pagination, sorting, language filtering, and page retry while preserving ID-based Details and Back navigation. Favorites add SwiftData snapshots, shared stars, independent tabs, and saved Details fallback. Settings add persisted System, Light, and Dark appearance. Increment 8 records the parity review evidence.
- **Shared behavior:** product requirements and acceptance criteria live in [`specs/`](../specs/). Platform implementations remain independent.

## iOS increments

| Increment | Status | Working result | Concepts and decisions |
| --- | --- | --- | --- |
| 1. Foundation | Implemented and reviewed | SwiftUI launch screen, shared scheme, test targets, formatting, CI, and setup documentation | Xcode targets/schemes, startup, toolchain, and project organization |
| 2. Search with fake data | Implemented and reviewed | Query input, validation, loading, results, empty/error states, and retry with controlled data | Swift models/enums, observable state, ownership, constructor injection, and fake-based tests |
| 3. Real GitHub search | Implemented and reviewed | Live first-page API search, incomplete-results notices, and rate-limit-aware retry | URLSession/Decodable, DTO mapping, repository actor, HTTP/transport failures, and cancellation |
| 4. Details | Implemented and reviewed | ID-based details, external GitHub URL, and back navigation preserving search state | NavigationStack, identity, destination lifetime, and restoration |
| 5. Complete search | Implemented and reviewed | Pagination, sorting, and language filtering | Request coordination, deduplication, pagination state, and page retry |
| 6. Favorites and offline access | Implemented and reviewed | Saved snapshots survive restart and provide offline details fallback | SwiftData, shared source of truth, cross-screen consistency, and persistence failures |
| 7. Settings | Implemented and reviewed | Persisted System default, Light, and Dark appearance | Preferences, application-wide ownership, and failed reads/writes |
| 8. Parity review | Implemented and reviewed | Shared acceptance criteria verified | Accessibility, lifecycle cases, remaining behavior gaps, and documentation |

Tests accompany each behavioral increment. The parity review adds a UI check for the accessible labels and values on the primary controls. Settings adds coverage for persisted appearance, read and save failures, pending writes, and navigation from both tabs. Favorites adds real in-memory/disk SwiftData tests for ordering, idempotence, reopening, and rollback, controlled observation/write coordination, offline lookup cancellation, and UI flows for cross-screen stars, failed writes, tab lifetime, and offline restart. Increment 5 adds immutable request snapshots, stale page callbacks, overlap deduplication, failed-page retry, the GitHub result cap, Link parsing, sort/filter encoding, and native option controls to that coverage. Search now has deterministic Swift Testing coverage for input validation, state transitions, retry, duplicate submissions, cancellation, ownership, and superseded responses. URLSession tests intercept HTTP with isolated URLProtocol fixtures, and rate-limit tests advance an injected clock. Details tests cover ID validation, metadata, canonical URLs, not-found/error states, retry, cancellation, and destination ownership. XCTest covers Search, Details, native Back, query/results/scroll preservation, link-opening feedback, and rotation without live network calls.

## How an increment progresses

1. Review the relevant product behavior and Android implementation.
2. Discuss native iOS options, the recommendation, and meaningful differences from Android.
3. Agree on a bounded scope and observable completion criteria.
4. Implement that scope, adding proportionate tests and documentation.
5. Review the code and validation results before starting the next increment.

Topics are introduced where they become useful. Search introduces value types, enums, protocols, and state ownership. Networking adds concurrency and cancellation. Favorites adds persistence and shared data consistency. UIKit interoperability can be a focused follow-up after the core app is complete.

## Open decisions

Accepted foundation choices are recorded in [ADR 0005](decisions/0005-ios-foundation.md). Upcoming decisions include:

- Feature-specific protocols, UI state, repository behavior, and persistence schema.
- Additional targets or packages if actual boundaries justify them.
- Physical-device signing and distribution.
- Accessibility review and localization beyond the native scalable-text and English baseline.
- Required CI checks and toolchain upgrade cadence.

Resolve decisions when their context is available and record consequential choices as ADRs. Later increments require separate agreement; completing one does not automatically start the next.
