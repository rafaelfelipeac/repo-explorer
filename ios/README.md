# Repo Explorer for iOS

This is the native iOS implementation of Repo Explorer, developed incrementally from an Android developer's perspective. The [Android app](../android/) provides the behavior and visual reference; iOS follows native architecture and lifecycle conventions.

Increment 6 adds persistent favorites, offline saved Details, and native Search/Favorites tabs to live GitHub Search. Pages request 30 repositories and stop at GitHub's 1,000-result boundary. Tapping a card loads fresh metadata by ID. Search and Details use URLSession/Decodable without authentication. Favorites use SwiftData on disk. Increment 7 adds a persisted System default, Light, or Dark appearance choice.

## Run and try Search

Open `RepoExplorer.xcodeproj` in Xcode 27.0, select the **RepoExplorer** scheme and **iPhone 17 (iOS 27.0)**, and run. Simulator builds do not require a development team or signing credentials. The deployment target is iOS 18.0; live search requires internet access.

Submit `swift` or `kotlin`, or use a GitHub query such as `repo:swiftlang/swift`. Search defaults to Best match; the native sort menu also offers Most stars and Recently updated. The Language sheet accepts a primary language name such as Swift, C++, or Common Lisp. Apply trims the name, a blank value removes the filter, and Cancel discards edits. Quotes, backslashes, and control characters show validation. Blank input shows validation without starting a request. Results tolerate absent description/language metadata and carry a notice when GitHub reports incomplete results, including an empty partial response.

Connectivity, timeout, invalid response, HTTP, and rate-limit failures have safe feedback. Retry uses the failed submitted query. During a rate-limit cooldown, Search and Retry are disabled until the reported time; editing remains available. No automatic retry is sent. Cancellation does not show an error, and superseded responses cannot replace the current results.

Changing an option after a search restarts page 1 for the submitted keyword while keeping any edited draft. Before the first search, options only configure the next submission. Scrolling near the last four rows requests the next page. A failed page keeps existing rows and offers footer Retry for that exact page. Overlapping IDs appear once, incomplete-result notices persist, and a cap notice explains when GitHub limits the search. New searches reset scrolling; appended pages preserve position.

The layout follows Android's query field, Search button, status heading, and metadata cards in one scrolling column. Keyboard submission and the button perform the same action. Editing the input leaves the displayed search associated with its original submitted query; Retry also uses that submitted query. Tapping a card opens Details. Back returns to the existing search draft, selected options, loaded pages, and scroll position. Details displays forks, optional update date, and a validated GitHub URL in addition to the Search metadata. The external-open action reports an OS handoff failure; unavailable repositories show an explicit not-found state. Each newly opened destination fetches again.

## Favorites and offline access

Save or remove a repository with the star on a Search/Favorites card or the loaded Details toolbar. The star is separate from the card's navigation action. Search, Favorites, and Details share confirmed favorite state. Pending writes disable that repository's favorite controls everywhere; failed writes keep the previous choice and show inline feedback. Failed reads offer Retry and disable changes until favorites can be read.

Favorites store metadata snapshots by GitHub ID, ordered by save time descending and then ID descending. Repeated saves do not overwrite a snapshot or move it in the list. Remove and save again to store newer metadata. Saved snapshots remain available after app restart without network access.

Details always requests GitHub first. A connectivity or timeout failure can show a labeled saved snapshot and Retry; other failures remain explicit. Successful live loads do not rewrite favorites. Removing a favorite while reading its offline snapshot leaves the current content readable but removes the persisted fallback for future visits.

Both tabs keep their own navigation stack and list position. Switching tabs preserves Search's draft, options, loaded pages, and existing Details destinations. Submitted Search work can finish while hidden; hidden Search does not prefetch more pages. Unfinished Details loading cancels when hidden and restarts on return, while completed content remains loaded. Favorite writes continue across navigation and tab changes. After app restart, favorites persist and Search/navigation start fresh.

## Appearance settings

Open Settings from the gear in the Search or Favorites toolbar. System default follows the device. Light and Dark override it across the app. A successful change applies immediately and survives restart. Options are disabled during a save. A failed save keeps the last confirmed appearance and offers Retry. A failed read also offers Retry and blocks changes until it succeeds.

## Organization

- `RepoExplorer/App/`: app startup, dependency composition, and the root that owns the Search, Favorites, and Settings view models.
- `RepoExplorer/Core/`: shared repository metadata/failures, GitHub client and DTO mapping, URL validation, layout values, failure messaging, and cooldown presentation.
- `RepoExplorer/Features/Search/Domain/`: the asynchronous search protocol, immutable request/options values, and paginated result envelope.
- `RepoExplorer/Features/Favorites/`: persistence contract, SwiftData record/store, shared observable state, and Favorites UI.
- `RepoExplorer/Features/Settings/`: appearance preference file, observable state, and Settings UI.
- `RepoExplorer/Features/Details/`: ID-based repository loading, destination-owned ViewModel, state, and Details UI.
- `RepoExplorer/Features/Search/Data/`: the live GitHub repository, request construction, response DTOs/mapping, HTTP failure mapping, and a sample repository for previews/tests.
- `RepoExplorer/Features/Search/Presentation/`: observable ViewModel, UI state, screen, option controls, visibility-driven paging, and metadata rows.
- `RepoExplorer/Resources/`: assets and English String Catalog.
- `RepoExplorerTests/Search/` and `Details/`: Swift Testing behavior/network tests and controlled asynchronous repositories.
- `RepoExplorerTests/Support/`: per-session URLProtocol responses shared by network tests.
- `RepoExplorerUITests/`: XCTest search flows and rotation validation, with screenshot attachments.
- `.swift-format`: four-space formatting using the pinned Xcode toolchain.

No external package or API token is required. Networking uses URLSession and Decodable. Favorites use SwiftData, and appearance uses a separate preference file. Swift Package Manager remains the dependency mechanism if a justified external dependency is added.

See the [setup and validation commands](../docs/development/ios-setup.md), [architecture](../docs/architecture/ios.md), [Search decision](../docs/decisions/0006-ios-sample-search.md), [live-search decision](../docs/decisions/0007-ios-live-search.md), [Details/navigation decision](../docs/decisions/0008-ios-details-and-navigation.md), [complete-search decision](../docs/decisions/0009-ios-complete-search.md), [favorites decision](../docs/decisions/0010-ios-favorites-and-offline-access.md), [appearance decision](../docs/decisions/0011-ios-appearance-settings.md), and [roadmap](../docs/roadmap.md). Build output and personal Xcode state are not committed.
