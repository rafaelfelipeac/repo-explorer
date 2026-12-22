# iOS Architecture

Repo Explorer implements native iOS features in discussed increments. Increments 1–4 established the app, live Search, Details, and navigation. Increments 5–7 added pagination and search options, offline favorites, and appearance settings. Increment 8 records the parity review. See [ADR 0005](../decisions/0005-ios-foundation.md), [ADR 0006](../decisions/0006-ios-sample-search.md), [ADR 0007](../decisions/0007-ios-live-search.md), [ADR 0008](../decisions/0008-ios-details-and-navigation.md), [ADR 0009](../decisions/0009-ios-complete-search.md), [ADR 0010](../decisions/0010-ios-favorites-and-offline-access.md), [ADR 0011](../decisions/0011-ios-appearance-settings.md), and [ADR 0012](../decisions/0012-ios-parity-review.md).

## Project and startup

The conventional `ios/RepoExplorer.xcodeproj` contains the app, Swift Testing target, and XCTest UI target, with the shared RepoExplorer scheme. Debug and Release use Swift 6 language mode, explicit actor isolation, and an iOS 18.0 deployment target. The app is initially iPhone-only.

RepoExplorerApp is the main-actor SwiftUI entry point. AppComposition constructs app-scoped dependencies once: an ephemeral URLSession, a GitHubClient actor, and independently replaceable Search, Details, Favorites, and Settings repositories. The session uses no URL cache, a 30-second request timeout, and a 60-second resource timeout. Constructor injection keeps dependency ownership visible without a container or service locator. No work is started by ViewModel initializers.

## Boundaries

Search, Details, Favorites, and Settings each have Presentation, Domain, and Data folders. Presentation contains views, observable ViewModels, and feature state. Domain contains feature protocols and result values. Data contains endpoint implementations and feature-specific response envelopes. These are logical boundaries inside one target.

Core/Model holds the immutable RepositorySummary and RepositoryFailure shared by both features. Core/Network holds GitHubClient, shared HTTP/transport mapping, the repository DTO/mapper, and canonical URL validation. Core/Presentation holds shared metadata/card rendering, favorite state/controls/feedback, named layout values, safe failure messages, and the view-scoped cooldown wake-up. Add shared code only when there are actual consumers; there are no framework-style forwarding layers or extra packages.

RepositorySummary contains the stable ID, name, owner, optional description/language, stars, forks, optional validated GitHub URL, and optional update Date. DTOs remain in Data/Core networking. Required metadata is decoded and validated without invented defaults; optional blank strings and malformed optional dates are omitted. An unusable URL does not discard the remaining metadata.

## Search state and ownership

RootView retains the main-actor observable SearchViewModel with State. SearchScreen receives an immutable state value, a query Binding, and main-actor action callbacks. Root constructs the Binding with a getter reading the ViewModel's current query and a setter calling editQuery. This preserves rapid edits without a second source of query state.

The editable draft stays separate from the immutable SearchRequest carried by loading/results/empty/failure state. A request combines the normalized keyword with a value snapshot of sort and optional validated language. Editing does not relabel results or change paging/retry requests. Option changes before a search only configure the next submission; later changes restart the submitted keyword at page 1 while preserving the draft. Selecting an unchanged option does nothing. Blank submission validates without disturbing active/result state. Duplicate submissions are ignored only while that exact request is loading. Completed searches can be explicitly refreshed.

RepositorySearch accepts a SearchRequest and page number through async throwing semantics. SearchResult contains summaries, incomplete, nextPage, and limitReached. SearchResults owns loaded rows and a separate available/loading/failure/end/limit pagination state. Appending preserves order and the first snapshot for each ID; incomplete is accumulated across pages, even an empty page. Failed pages retain rows and retry their original request/page.

The ViewModel owns one active task, cancels superseded work, captures itself weakly across suspension, and checks cancellation/request identity before publishing. Each replacement search advances a generation. Visibility callbacks carry that generation, request, and page, so a late callback cannot start a page for a replacement search, even an identical refreshed query. SearchRepositoryButton requests the next page when a row among the last four becomes visible using onScrollVisibilityChange, available from iOS 18. Covered Search does not initiate prefetch; returning can resume it. Root disappearance cancels work; pushing Details covers Search without removing its root owner.

SearchScreen scrolls to its controls on a replacement generation and keeps position on append. Native Menu/Picker presents sort. A sheet owns pending language text locally until Apply; Cancel and swipe dismissal discard it. Controls stack vertically at accessibility text sizes. No parallel field state is added to the ViewModel.

## Navigation and Details

Root owns the selected tab and a typed AppRoute array for each NavigationStack inside TabView. Search and Favorites keep independent stacks, and the native tab bar remains available in Details. Search cards forward only their repository ID. Native Back and swipe-back remove the Details route. Search and its ScrollView remain owned by the existing root, preserving draft, displayed results, and position without a new search. This is tested with a long controlled list and a draft different from the submitted query.

DetailsDestination owns its observable DetailsViewModel through State. Its entry task starts the ViewModel-owned request once, and its disappearance explicitly cancels it. The explicit hook matters because starting an unstructured task does not transfer its lifetime to the triggering SwiftUI task. Completed/error state survives reappearance; a new destination constructs a new owner and starts a fresh load.

RepositoryDetailsLoading loads one repository by Int64 ID. Invalid IDs avoid HTTP, the response ID must match, 404 becomes not-found, and recoverable failures retry that same ID. Cancellation is not an error; request identity and weak capture reject late responses after leaving. DetailsScreen renders state and forwards Retry. It keeps URL-opening feedback locally and invokes the environment openURL action only after a button press, avoiding replayed external-opening effects.

Details follows Android's content order: name/owner, optional description, language, stars, forks, optional update date, canonical URL, and external-open action. It uses the native navigation bar and Back gesture. The toolbar star appears for loaded live/saved metadata and uses shared favorite state. A connectivity/timeout failure reads a saved snapshot by ID, labels it, and offers live Retry. Other failures do not use saved data. A failed/missing saved lookup preserves the original network failure. Cancellation and request identity guard this second async boundary too; lookup does not retain a discarded destination. Back restoration here is in-memory; persistent navigation restoration and deep links are not implemented.

## Favorites persistence and shared state

Root retains one main-actor observable FavoritesViewModel across both tabs and Details. Screens receive values and callbacks; Search and Details do not maintain their own saved-ID sets. The view model observes one ordered asynchronous stream and owns per-ID writes, pending targets, and failures. Controls remain pending until both the write returns successfully and observation confirms its target state. Changes for different IDs can be requested independently. No optimistic favorite update is published, and navigating away does not cancel a write.

FavoritesRepository provides observation, save, remove, and saved-snapshot lookup. SwiftDataFavoritesRepository opens its container lazily on its actor and creates a private ModelActor worker there. Opening/fetching/writing stays outside the main UI actor. FavoriteRecord is a persistence-only model with a unique GitHub ID, repository metadata, and savedAt; only immutable RepositorySummary values cross the boundary. URLs are revalidated on read. Sort order is savedAt descending, then ID descending. Existing IDs keep their original snapshot/time; removing an absent ID is harmless.

The worker creates a clean operation context with autosave disabled for each read/write. This prevents a failed deletion cached after rollback on iOS 18 from leaking into later operations; all contexts remain confined to the same serial actor. It prepares the result values before committing, explicitly saves inserts/removals, and rolls back on failure. Successful commits publish already-prepared ordered snapshots to observers; a post-commit fetch failure cannot misreport a committed write as failed. Streams initially emit the current state, buffer the newest snapshot, and remove subscriptions on termination. All app writes use this repository; there are no external writers or CloudKit synchronization to reconcile.

Failed opening/reading is retryable without silently switching to memory or erasing data. The Favorites screen distinguishes loading, empty, loaded, and read failure. Unknown favorite state disables changes while Search remains available. Per-ID write failures preserve the confirmed choice. The app's normal store lives in Application Support; previews and ordinary UI fixtures use isolated memory stores, while restart tests use separate temporary test-store identities. The initial schema is established here; future model changes must plan and test migration without deleting saved data.

Search work can finish while its tab is hidden, but visibility and selected-tab/route checks prevent hidden prefetch. Each Details destination cancels unfinished loading when hidden, restarts unfinished work on return, and retains completed state. Tab changes retain in-memory navigation and scrolling. Favorites and appearance survive process restart. Removing a favorite does not erase an already displayed offline snapshot or update it automatically.

## Appearance settings

Search and Favorites open Settings through a native toolbar button on their own navigation stacks. One root-owned SettingsViewModel publishes the confirmed choice. RootView applies it with `preferredColorScheme`. System default lets SwiftUI follow the device. Appearance changes preserve navigation and search state.

FileSettingsRepository serializes the Codable preference in Application Support. A missing file starts in System default. Other read failures expose Retry and block writes. After an atomic write succeeds, the selected row and app appearance update. Choices are disabled while a save is pending. Failed saves keep the confirmed choice and expose Retry. Android’s activity-scoped SettingsViewModel and Preferences DataStore serve corresponding roles.

## Networking and concurrency

GitHubClient is an actor protecting shared cooldown state. It constructs GET requests with the shared API version/media headers and iOS user agent, preserves literal plus signs, performs URLSession work asynchronously, and maps transport/HTTP errors. The response wrapper preserves data and the Link header. Search requests 30 items per page, builds its own next-page URL, and continues only with a full raw page and a next relation. Empty/short pages, absent next links, and the 1,000-result boundary stop paging. Page 34 contributes at most 10 items. Sort/order are omitted for Best match and use descending stars/updated otherwise; a validated language becomes a quoted query qualifier. Details isolates the undocumented numeric-ID endpoint. Feature repositories decode and map responses outside the main actor, checking cancellation before publishing values.

Primary cooldowns follow GitHub's response resource bucket; secondary/Retry-After cooldowns apply across features. Deadlines honor Retry-After and exhausted-quota reset times, never shorten a known relevant deadline, and fall back to a minute when necessary. There is no automatic retry. An injected clock makes enforcement deterministic. RetryCooldown owns only display time and sleeps once until the deadline, cancelled by SwiftUI when the view disappears or deadline changes.

An observable Swift class is not an Android lifecycle ViewModel. Observation tracks changes, actor isolation protects concurrency, State/ARC determine ownership, and explicit task lifetime determines cancellation. None provides persistence across app restarts.

## Validation

Swift Testing covers Search and Details state transitions, ownership, retry, cancellation, stale responses, request construction, required/optional metadata, HTTP/transport failures, resource-specific/shared cooldowns, and canonical URL validation. URLProtocol fixtures isolate each session/host; controlled repositories release responses explicitly and test clocks advance without timed sleeps.

XCTest verifies sorting, language validation/clearing/cancel, page retry and cooldown, result-limit feedback, loaded-page preservation, Search, Details loading/retry/not-found, native Back, search scroll/draft/results restoration, fresh destination loads, cooldown controls, rejected external opening, and rotation. Debug-only composition supplies fixtures; normal Debug and Release use GitHub. UI tests make no live calls and rejected-open tests inject an environment action without leaving the app. See the [setup guide](../development/ios-setup.md) for commands and scenarios.
