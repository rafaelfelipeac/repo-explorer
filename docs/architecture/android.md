# Android Architecture Direction

The Android application is the reviewed functional reference. It uses lightweight MVI-style unidirectional data flow.

## State and dependencies

Composables render immutable UI state and dispatch user actions. ViewModels coordinate state, cancel/launch structured coroutine work, and expose `StateFlow`; one-time effects are modeled separately only when state cannot represent them safely. Domain operations express meaningful business rules. Repositories isolate GitHub and local persistence behavior, backed by Retrofit/OkHttp and Room data sources.

Koin provides explicit, replaceable dependency wiring. The application loads shared networking bindings and feature bindings from Search, Favorites, Details, and Settings. Tests substitute fakes at the repository boundaries.

## Package boundaries

The single Gradle `:app` module groups code by feature. Search owns its Retrofit service, query models, and search repository. Shared Retrofit setup, DTO mapping, and repository failure models live in `core`. Favorites owns its Room database, mappings, and repository. Details owns its service, repository contract and implementation, ViewModel, UI state, actions, and screen. A shared presentation model represents each repository’s favorite state for cards and the Details toolbar. Each feature contains the presentation, domain, data, and DI packages that it uses. Keep UI state and actions in dedicated files beside the ViewModel.

`app.navigation` owns the navigation graph and adapts state and callbacks where features meet. `core` holds the shared repository model, canonical URL validation, date formatting, and reusable Compose components. Place JVM and instrumented tests in packages that mirror the code or feature they cover.

The activity-scoped Settings ViewModel observes the theme preference through its repository. Preferences DataStore is the source of truth, with one store instance supplied by Koin. MainActivity collects that state with lifecycle awareness and passes it to `RepoExplorerTheme`, which applies it across navigation. Settings renders the same state and dispatches theme changes, updating the selected value after persistence confirms it. See [ADR 0004](../decisions/0004-android-theme-preferences.md).

Use `RepoExplorerTheme` for the app's Material 3 theme. Import named spacing, padding, and progress indicator sizes from `Dimens`, and import `MaterialTheme` properties explicitly. Keep user-facing copy in string resources.

## Quality expectations

Collect flows with lifecycle awareness, keep business logic out of Composables, make state externally immutable, model errors explicitly, test reducers/ViewModels/repositories with controlled fakes, and validate migrations when persistence changes.

The search ViewModel cancels the previous request on new submission and checks cancellation before publishing results. The GitHub repository maps transport and server errors into domain failures. The search screen signals when the user nears the end of the list. The ViewModel keeps the submitted keyword and options together for pagination and retry. Changing the sort or language replaces the active search at page one. The ViewModel keeps loaded items visible during a page retry and merges pages by repository ID. The data layer uses GitHub’s next link and search cap to decide when to stop. The [setup guide](../development/android-setup.md) lists the minimum SDK and pinned tooling.

Navigation Compose passes only the repository ID to Details. A destination-scoped ViewModel is created through Koin and retained in the navigation back stack. The ViewModel requests metadata through its repository and exposes loading, loaded, and error states. Retry uses the same ID and respects server rate-limit reset times. Clearing the destination cancels its work.

A connectivity or timeout failure can recover a Room favorite snapshot with an explicit saved-copy message. The Details ViewModel retains that displayed snapshot if the favorite is later removed. The root retains each list position and projects persisted favorite state into cards and the toolbar. Restoring a Details destination after process death starts a fresh ID-based request. See [ADR 0003](../decisions/0003-id-based-repository-details.md).

The data mapper accepts only canonical HTTPS links for the matching repository on `github.com`. The details screen shows a message when a usable link is absent. The activity opens a valid link via Android's browsable `ACTION_VIEW` intent and reports failures to the screen.

The activity-scoped Favorites ViewModel uses one Room flow for the Favorites list and the Details toggle. It waits for the persisted state before enabling another write to the same repository. A write failure leaves the last confirmed state visible. See [ADR 0002](../decisions/0002-android-offline-favorites.md) for the storage decision.
