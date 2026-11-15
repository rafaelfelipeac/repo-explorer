# Project and Learning Roadmap

The phases are sequential in purpose, not deadline-bound. A phase should produce usable understanding and reviewed artifacts rather than exhaustive theory.

## Phase 1 — iOS fundamentals and Android equivalences

Cover Swift syntax and semantics, structs/classes, optionals, protocols, extensions, enums, closures, generics, errors, ARC, SwiftUI state, UIKit fundamentals, concurrency, manual DI, networking, persistence, navigation, testing, SPM, Xcode, and CI. For each topic: concise concept, Android approach, iOS approach, important differences, a small example, and common mistakes.

**Exit signal:** the learner can recognize the major elements of a native iOS codebase and explain their Android analogues without needing comprehensive language mastery.

## Phase 2 — Android reference application

Initialize the native Android project, approve architecture details, and implement Repo Explorer against the shared specifications. Codex may drive implementation. Validate builds, tests, core flows, architecture, and documentation before declaring the behavior baseline stable.

The foundation is a buildable Compose launcher with lint and an emulator smoke test. The first product increment is keyword search with loading, results, empty, and error states, followed by details, favorites, pagination, sorting, and language filtering.

## Phase 3 — Guided iOS application

Proceed only by explicit milestone request:

1. Xcode project setup and organization.
2. Domain models and repository contracts.
3. URLSession networking and Codable mapping.
4. Manual dependency composition.
5. Observable ViewModels and UI state.
6. SwiftUI search and result screens.
7. NavigationStack details flow.
8. SwiftData favorites.
9. Pagination, sort/filter, offline behavior, and errors.
10. Swift Testing/XCTest and test doubles.
11. One small UIKit screen as a focused exercise.

Each milestone explains the problem, Android equivalent, native iOS approach, decisions, implementation increment, validation, and learning points. Do not automatically start the next milestone.

## Phase 4 — comparison and consolidation

Validate cross-platform acceptance criteria, compare architectures without forcing symmetry, close documentation gaps, record lessons externally in personal notes, and identify follow-up experiments.

## Open decisions

- iOS deployment target and Xcode/Swift versions.
- iOS project identifier and signing/team configuration.
- Exact Android module boundaries and iOS target/package boundaries after project creation.
- Repository search page size and favorite refresh policy.
- Accessibility and localization scope beyond the initial English baseline.
- Static analysis/formatting tools and version-pinning strategy.
- iOS CI runner, simulator device/OS, and artifact retention. Required-check policy for both platforms.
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
