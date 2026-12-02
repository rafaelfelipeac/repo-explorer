# Repo Explorer for iOS

This is the native iOS implementation of Repo Explorer, developed incrementally from an Android developer's perspective. The [Android app](../android/) provides the behavior and visual reference; iOS follows native architecture and lifecycle conventions.

Increment 4 adds ID-based Details and native Back navigation to live GitHub Search. Search fetches the first page of up to 30 repositories; tapping a card loads fresh metadata by ID. Both use URLSession/Decodable without authentication. Pagination, sorting, filters, favorites, and settings arrive in later, separately agreed increments.

## Run and try Search

Open `RepoExplorer.xcodeproj` in Xcode 27.0, select the **RepoExplorer** scheme and **iPhone 17 (iOS 27.0)**, and run. Simulator builds do not require a development team or signing credentials. The deployment target is iOS 18.0; live search requires internet access.

Submit `swift` or `kotlin`, or use a GitHub query such as `repo:swiftlang/swift`. Search requests use GitHub's default best-match ordering. Blank input shows validation without starting a request. Results tolerate absent description/language metadata and carry a notice when GitHub reports incomplete results, including an empty partial response.

Connectivity, timeout, invalid response, HTTP, and rate-limit failures have safe feedback. Retry uses the failed submitted query. During a rate-limit cooldown, Search and Retry are disabled until the reported time; editing remains available. No automatic retry is sent. Cancellation does not show an error, and superseded responses cannot replace the current results.

The layout follows Android's query field, Search button, status heading, and metadata cards in one scrolling column. Keyboard submission and the button perform the same action. Editing the input leaves the displayed search associated with its original submitted query; Retry also uses that submitted query. Tapping a card opens Details. Back returns to the existing search draft, results, and scroll position. Details displays forks, optional update date, and a validated GitHub URL in addition to the Search metadata. The external-open action reports an OS handoff failure; unavailable repositories show an explicit not-found state. Each newly opened destination fetches again.

## Organization

- `RepoExplorer/App/`: app startup, dependency composition, and the root that owns the Search ViewModel.
- `RepoExplorer/Core/`: shared repository metadata/failures, GitHub client and DTO mapping, URL validation, layout values, failure messaging, and cooldown presentation.
- `RepoExplorer/Features/Search/Domain/`: the asynchronous search protocol and search result envelope.
- `RepoExplorer/Features/Details/`: ID-based repository loading, destination-owned ViewModel, state, and Details UI.
- `RepoExplorer/Features/Search/Data/`: the live GitHub repository, request construction, response DTOs/mapping, HTTP failure mapping, and a sample repository for previews/tests.
- `RepoExplorer/Features/Search/Presentation/`: observable ViewModel, UI state, screen, metadata row, and named layout values.
- `RepoExplorer/Resources/`: assets and English String Catalog.
- `RepoExplorerTests/Search/` and `Details/`: Swift Testing behavior/network tests and controlled asynchronous repositories.
- `RepoExplorerTests/Support/`: per-session URLProtocol responses shared by network tests.
- `RepoExplorerUITests/`: XCTest search flows and rotation validation, with screenshot attachments.
- `.swift-format`: four-space formatting using the pinned Xcode toolchain.

No external package or API token is required. Networking uses URLSession/Decodable; future persistence follows the agreed SwiftData direction. Swift Package Manager remains the dependency mechanism if a justified external dependency is added.

See the [setup and validation commands](../docs/development/ios-setup.md), [architecture](../docs/architecture/ios.md), [Search decision](../docs/decisions/0006-ios-sample-search.md), [live-search decision](../docs/decisions/0007-ios-live-search.md), [Details/navigation decision](../docs/decisions/0008-ios-details-and-navigation.md), and [roadmap](../docs/roadmap.md). Build output and personal Xcode state are not committed.
