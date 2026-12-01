# Project and Learning Roadmap

The phases are sequential in purpose, not deadline-bound. A phase should produce usable understanding and reviewed artifacts rather than exhaustive theory.

## Phase 1 — iOS fundamentals and Android equivalences

Introduce concepts alongside the working increment that needs them, rather than completing a separate language course first. The learner discusses decisions and reviews the implementation; Codex writes the code after the increment is explicitly approved. Explain the Android equivalent and the important native differences.

Topics include Swift value/reference semantics, optionals, enums, protocols, ARC, SwiftUI state and ownership, actor isolation, cancellation, networking, persistence, navigation, testing, Xcode, Swift Package Manager, and CI. Small UIKit work is an optional follow-up after the core product.

**Exit signal:** the learner can recognize and explain the implemented code and its ownership decisions without needing comprehensive language mastery.

## Phase 2 — Android reference application

Initialize the native Android project, approve architecture details, and implement Repo Explorer against the shared specifications. Codex may drive implementation. Validate builds, tests, core flows, architecture, and documentation before declaring the behavior baseline stable.

The foundation is a buildable Compose launcher with lint and an emulator smoke test. The first product increment is keyword search with loading, results, empty, and error states, followed by details, favorites, pagination, sorting, and language filtering.

## Phase 3 — Guided iOS application

Proceed only by explicit increment request. Discuss intended behavior, Android references, iOS options, the recommendation, scope, and completion criteria before implementation. After validation, review the result before moving on. Tests accompany every behavioral increment.

| Increment | Working result | Main decisions and learning points |
| --- | --- | --- |
| 1. Foundation | SwiftUI launch screen, shared scheme, test targets, formatting, CI, and setup documentation | Xcode targets/schemes, startup, toolchain, and project organization; implemented before Search |
| 2. Search with fake data | Search presents loading, results, empty, validation, and error states | Swift models/enums, observable feature state, ownership, constructor injection, and fake-based tests |
| 3. Real GitHub search | First-page API search | URLSession/Codable, error mapping, async/await, cancellation, and superseded responses |
| 4. Details | ID-based details, external GitHub URL, back navigation preserving search state | NavigationStack, identity, destination lifetime, and restoration |
| 5. Complete search | Pagination, sorting, and language filtering | Request coordination, deduplication, pagination state, and page retry |
| 6. Favorites and offline access | Saved snapshots survive restart and provide offline details fallback | SwiftData, shared source of truth, consistency, and persistence failures |
| 7. Settings | Persisted System default, Light, and Dark appearance | Preferences, application-wide ownership, and failed reads/writes |
| 8. Parity review | Shared acceptance criteria verified | Accessibility, lifecycle cases, remaining behavior gaps, and documentation |

Increment 1 is authorized; later increments are not automatically authorized by its completion. Its build and UI smoke checks validate the foundation, not product feature coverage. The Swift Testing target is intentionally ready for meaningful tests in Increment 2.

## Phase 4 — comparison and consolidation

Validate cross-platform acceptance criteria, compare architectures without forcing symmetry, close documentation gaps, record lessons externally in personal notes, and identify follow-up experiments.

## Open decisions

Foundation choices are recorded in [ADR 0005](decisions/0005-ios-foundation.md). Later decisions include:

- Feature-specific protocols, state models, repository behavior, and persistence schema.
- Extracting iOS packages or targets if actual boundaries justify it.
- Physical-device signing/team configuration and distribution.
- Accessibility review and localization beyond English and the native scalable-text baseline.
- Required-check policy for both platforms; runner/toolchain upgrade cadence.
- Open-source license.

Resolve decisions at the latest responsible moment and record consequential choices as ADRs.

## Suggested external Obsidian structure

The following is a suggestion only; these files must not be created by repository bootstrap:

```text
Mobile Engineering/
├── 00 - Overview.md
├── 01 - Android vs iOS.md
├── 02 - Swift Fundamentals.md
├── 03 - UI and State Management.md
├── 04 - Concurrency and Memory.md
├── 05 - Architecture and DI.md
├── 06 - Networking and GraphQL.md
├── 07 - Testing and Tooling.md
└── Repo Explorer/
    ├── Learning Journal.md
    ├── Architecture Comparisons.md
    └── Lessons Learned.md
```
