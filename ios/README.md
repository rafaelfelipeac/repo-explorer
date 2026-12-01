# Repo Explorer for iOS

This is the native iOS implementation of Repo Explorer, developed incrementally from an Android developer's perspective. The [Android app](../android/) provides the behavior reference; iOS follows its own native architecture and lifecycle conventions.

Increment 1 is implemented and reviewed: a SwiftUI welcome screen, a shared Xcode scheme, a Swift Testing unit-test target, and an XCTest launch/rotation smoke test. Search is the next increment to discuss; the remaining product features are planned.

Open `RepoExplorer.xcodeproj` in Xcode 27.0, select the **RepoExplorer** scheme and **iPhone 17 (iOS 27.0)**, and run. Simulator builds do not require a development team or signing credentials. The deployment target is iOS 18.0.

## Organization

- `RepoExplorer/App/`: the SwiftUI entry point and root view.
- `RepoExplorer/Resources/`: assets and English String Catalog.
- `RepoExplorerTests/`: Swift Testing support; behavioral tests start with Search.
- `RepoExplorerUITests/`: XCTest launch and rotation validation, with screenshot attachments.
- `.swift-format`: four-space Swift formatting, using the pinned Xcode toolchain.

The app has no external dependencies. Future features use Observation, Swift Concurrency, URLSession/Codable, SwiftData, NavigationStack, and constructor injection. Swift Package Manager is the dependency mechanism if a justified external dependency is added; there is currently nothing to resolve.

See the [setup and validation commands](../docs/development/ios-setup.md), [architecture](../docs/architecture/ios.md), [foundation decision](../docs/decisions/0005-ios-foundation.md), and [roadmap](../docs/roadmap.md). Build output and personal Xcode state are not committed.
