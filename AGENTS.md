# AI Agent Instructions

## Project purpose

Repo Explorer is a GitHub repository browser with independent native Android and iOS applications. The project studies iOS development from an Android developer's perspective: Android provides the reviewed behavior reference, and iOS is implemented in small, discussed increments. Present the repository as an app project with clear technical comparisons and accurate platform status.

## Working principles

- Treat `specs/` as the source of truth for shared product behavior.
- Keep Android and iOS build systems, dependencies, persistence, tests, and architecture independent. Do not add shared runtime code or Kotlin Multiplatform.
- Prefer idiomatic platform designs over mechanically identical abstractions.
- Use lightweight presentation/domain/data boundaries, adding abstractions only when they improve clarity or testability.
- Test meaningful behavior, state transitions, repository behavior, and failures. Do not rely on implementation-detail tests.
- Keep documentation accurate when behavior, setup, or architectural decisions change. Record consequential decisions as ADRs.

## Required rules

1. **Do not automatically implement future iOS increments.** The iOS implementation is intentionally educational. Implement only the increment explicitly requested.
2. **Android implementation may be AI-driven.** Codex may implement complete Android features when requested, provided architecture, tests, and functional requirements are respected.
3. **Shared specifications are the source of truth.** Android and iOS must implement the same approved functional behavior.
4. **Personal study notes are not repository documentation.** Do not create or commit private study notes, and do not access external note collections without explicit permission.
5. **Keep the repository public-safe.** Never include employer references, internal code, proprietary documentation, private credentials, personal data, or confidential information.
6. **Avoid overengineering.** Do not introduce complexity solely to demonstrate architectural concepts.
7. **Explain important iOS decisions.** When implementing iOS increments, explain relevant native concepts, lifecycle/ownership implications, and Android equivalents.
8. **Keep documentation accurate.** Update repository documentation when implementation decisions change.

## Platform expectations

### Android

Use Kotlin, Jetpack Compose, lightweight MVI/UDF, immutable UI state, Coroutines and StateFlow, Koin, Retrofit/OkHttp, Room, and Navigation Compose unless an approved ADR changes the direction. Keep business logic outside Composables and make dependencies replaceable in tests.

Inside `:app`, group Android code and tests by feature, keep UI state and actions beside the ViewModel in dedicated files, and use the shared theme and named dimensions. Follow the [Android architecture guide](docs/architecture/android.md#package-boundaries) for package and Compose conventions.

### iOS

Use Swift, SwiftUI, Observation, Swift Concurrency, URLSession/Codable, SwiftData, NavigationStack, and manual constructor injection unless an approved ADR changes the direction. Respect actor isolation, cancellation, ARC, and value semantics. Do not mirror Android abstractions when Apple-native patterns are clearer.

Use blank lines to separate logical steps in Swift methods, closures, and tests: validation, cancellation, state updates, request work, and result handling. Keep related assignments, simple model fields, and SwiftUI modifier chains together. Favor readable groups over dense sequences or a blank line after every statement.

## Documentation boundary

Repository documentation serves users and contributors. Lead with Repo Explorer, distinguish implemented behavior from planned work, and connect iOS concepts to concrete Android examples. Keep setup reproducible and technical decisions public-safe. Private reflections and personal study notes remain outside this repository.

## Change checklist

- Confirm the request authorizes the relevant platform increment.
- Review affected shared specifications and acceptance criteria.
- Add or update tests in proportion to the behavioral risk.
- Run the narrowest relevant validation, then the platform suite when available.
- Update setup, architecture, CI, and ADR documentation as needed.
- Verify no credentials, machine-local paths, or private material are included.
