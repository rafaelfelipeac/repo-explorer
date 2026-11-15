# Android Architecture Direction

The Android application is the reviewed functional reference. It will use a lightweight MVI-style unidirectional data flow without a third-party MVI framework.

## Planned flow

Composables render immutable UI state and dispatch user actions. ViewModels coordinate state, cancel/launch structured coroutine work, and expose `StateFlow`; one-time effects are modeled separately only when state cannot represent them safely. Domain operations express meaningful business rules. Repositories isolate GitHub and local persistence behavior, backed by Retrofit/OkHttp and Room data sources.

Koin provides explicit, replaceable dependency wiring. The composition root owns production modules; tests substitute fakes at meaningful boundaries.

## Boundaries

- **Presentation:** Compose screens, navigation, ViewModels, state/actions/effects.
- **Domain:** platform-neutral-in-concept entities, errors, repository contracts, justified use cases.
- **Data:** API DTOs/mappers, network client, Room entities/DAOs, repository implementations.

Begin with package boundaries inside a small app module. Add Gradle modules only when dependency direction, build performance, or ownership provides concrete value.

## Quality expectations

Collect flows with lifecycle awareness, keep business logic out of Composables, make state externally immutable, model errors explicitly, test reducers/ViewModels/repositories with controlled fakes, and validate migrations when persistence changes.

The initial project contains one `:app` module. See the [setup guide](../development/android-setup.md) for the minimum SDK and pinned tooling. The first feature will establish the presentation, domain, and data package boundaries.
