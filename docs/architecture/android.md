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

The project contains one `:app` module. Search implements these boundaries in the `presentation.search`, `domain`, and `data` packages. `RepoExplorerApplication` wires them through Koin. The search ViewModel cancels the previous request on new submission and checks cancellation before publishing results. The GitHub repository maps transport and server errors into domain failures. The search screen signals when the user nears the end of the list. The ViewModel keeps the submitted keyword and options together for pagination and retry. Changing the sort or language replaces the active search at page one. The ViewModel keeps loaded items visible during a page retry and merges pages by repository ID. The data layer uses GitHub’s next link and search cap to decide when to stop. The [setup guide](../development/android-setup.md) lists the minimum SDK and pinned tooling.

Navigation Compose passes a repository ID and its source to Details. The destination reads an existing search result or favorite snapshot without another API request. The root retains each list position across navigation. If Android restores a Details route after process death, the app can recover a saved snapshot from Room. An unsaved snapshot that is no longer in memory shows an unavailable message.

The data mapper accepts only canonical HTTPS links for the matching repository on `github.com`. The details screen shows a message when a usable link is absent. The activity opens a valid link via Android's browsable `ACTION_VIEW` intent and reports failures to the screen.

The activity-scoped Favorites ViewModel uses one Room flow for the Favorites list and the Details toggle. It waits for the persisted state before enabling another write to the same repository. A write failure leaves the last confirmed state visible. See [ADR 0002](../decisions/0002-android-offline-favorites.md) for the storage decision.
