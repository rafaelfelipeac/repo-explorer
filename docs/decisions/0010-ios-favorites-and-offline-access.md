# ADR 0010: iOS favorites and offline access

- Status: Accepted
- Date: 2026-12-04

## Context

Increment 6 adds the shared Favorites behavior already implemented on Android: persisted snapshots, stars across Search/Favorites/Details, explicit persistence failures, and network-first Details with connectivity/timeout fallback. Search state must survive the new primary navigation. Settings remain a separate increment.

## Decision

Use SwiftData behind a Sendable FavoritesRepository contract: observe ordered favorites, save a snapshot, remove by ID, and read a saved snapshot. FavoriteRecord is a persistence-only model containing the repository metadata plus savedAt. GitHub ID is unique. Repeated saves preserve the first snapshot and save time; removing an absent ID is harmless. Order by savedAt descending and ID descending. Revalidate canonical URLs when mapping stored data to immutable RepositorySummary values.

Create the container lazily inside the repository actor and give a private ModelActor worker sole ownership of operation contexts. Each operation starts with a clean context so failed deletion state cached after rollback on iOS 18 cannot leak into later work. Use disk storage in Application Support, disable context autosave, explicitly save, and roll back failed writes. Prepare the ordered value snapshot before saving so publication cannot turn a committed write into a reported failure. Publish only after success. All app writes go through this actor; CloudKit and external writers are outside scope.

Observation uses AsyncThrowingStream with an initial ordered snapshot and newest-value buffering. One root-owned, main-actor observable FavoritesViewModel observes it for every screen. It tracks per-ID pending targets and failures, and releases a pending control only after both successful completion and an observed committed target. Screens render values and forward callbacks. Failed writes keep the prior confirmed choice; failed opening/reading offers Retry and disables favorite changes without disabling Search. Never silently fall back to memory, delete the store, or present a read failure as an empty list.

Search and Favorites use a native TabView with independent NavigationStacks and paths. The tab bar remains available in Details. Switching tabs preserves drafts, options, loaded pages, scrolling, and destination history. Submitted Search work may finish while hidden; hidden Search cannot initiate page prefetch. Details cancels unfinished loading when hidden and restarts it on return, while completed/error state survives. Favorite writes belong to the shared owner and continue across navigation. After process restart, favorites persist; Search and paths start fresh.

Cards expose separate navigation and favorite buttons. Details exposes its star only for loaded live/saved metadata. Pending favorite controls stay disabled for that ID across screens; failed operations show inline feedback and allow retry. Favorites distinguishes loading, empty, loaded, and read failure.

Details still requests GitHub by ID first. Only connectivity or timeout failures may read a saved snapshot and show a clear notice plus live Retry. Missing/unreadable saved data preserves the original network failure. Guard cancellation and identity after the saved lookup, without retaining the destination across suspension. Live success never changes the stored favorite. Removing a favorite leaves an already displayed snapshot readable but removes future persisted fallback.

## Alternatives considered

- View-local SwiftData queries/writes would spread persistence and failure coordination across three consumers.
- Optimistic stars would require reverting a visible choice after failed persistence.
- IDs alone would not provide offline metadata.
- Automatic upserts would refresh metadata and save order against the snapshot contract.
- One shared navigation path would combine independent tab histories.
- Replacing a failed disk store with memory would hide the failure to persist across restart.

## Consequences

Persistence, observation, UI ownership, and network fallback have explicit boundaries. Real disk/in-memory tests validate snapshots and rollback, controlled fakes validate async ordering and lifetime, and UI tests validate tabs, shared controls, failures, and offline restart. The initial schema is introduced here; future schema changes require deliberate migration design and disk compatibility tests. No external dependency, account, synchronization, or settings behavior is added.

## References

- [Shared acceptance criteria](../../specs/acceptance-criteria.md)
- [Android offline favorites](0002-android-offline-favorites.md)
- [iOS navigation ownership](0008-ios-details-and-navigation.md)
- [SwiftData ModelActor](https://developer.apple.com/documentation/swiftdata/modelactor)
- [SwiftData ModelContext](https://developer.apple.com/documentation/swiftdata/modelcontext)
- [SwiftUI tabs](https://developer.apple.com/documentation/swiftui/enhancing-your-app-content-with-tab-navigation)
