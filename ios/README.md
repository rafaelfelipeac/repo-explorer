# Repo Explorer for iOS

This is the native iOS implementation of Repo Explorer, developed incrementally from an Android developer's perspective. The [Android app](../android/) provides the behavior and visual reference; iOS follows native architecture and lifecycle conventions.

Increment 2 adds a working Search screen using **fictional local sample repositories**, clearly labeled in the app. No GitHub requests are made. Live search, Details, pagination, filters, favorites, and settings arrive in later, separately agreed increments.

## Run and try Search

Open `RepoExplorer.xcodeproj` in Xcode 27.0, select the **RepoExplorer** scheme and **iPhone 17 (iOS 27.0)**, and run. Simulator builds do not require a development team or signing credentials. The deployment target is iOS 18.0.

Submit `swift` to see two example repositories, `kotlin` for a Compose example, or `minimal` for a repository without optional description/language metadata. Matching is case-insensitive against the local name, owner, description, and language fields. An unmatched term shows an empty state. Submitting blank input shows validation without starting a search. A short sample-only delay makes loading visible.

The layout follows Android's query field, Search button, status heading, and metadata cards in one scrolling column. Keyboard submission and the button perform the same action. Editing the input leaves the displayed search associated with its original submitted query; Retry also uses that submitted query. Rows are informational until Details is introduced.

## Organization

- `RepoExplorer/App/`: app startup, dependency composition, and the root that owns the Search ViewModel.
- `RepoExplorer/Features/Search/Domain/`: immutable repository summaries, the asynchronous search protocol, and failure values.
- `RepoExplorer/Features/Search/Data/`: the local sample repository implementation.
- `RepoExplorer/Features/Search/Presentation/`: observable ViewModel, UI state, screen, metadata row, and named layout values.
- `RepoExplorer/Resources/`: assets and English String Catalog.
- `RepoExplorerTests/Search/`: Swift Testing behavior tests and a manually controlled asynchronous fake.
- `RepoExplorerUITests/`: XCTest search flows and rotation validation, with screenshot attachments.
- `.swift-format`: four-space formatting using the pinned Xcode toolchain.

No external package is required. Future networking and persistence follow the agreed URLSession/Codable and SwiftData direction. Swift Package Manager remains the dependency mechanism if a justified external dependency is added.

See the [setup and validation commands](../docs/development/ios-setup.md), [architecture](../docs/architecture/ios.md), [Search decision](../docs/decisions/0006-ios-sample-search.md), and [roadmap](../docs/roadmap.md). Build output and personal Xcode state are not committed.
