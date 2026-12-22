# Repo Explorer

A native GitHub repository browser for Android and iOS, built to study iOS development from an Android developer's perspective.

[![Android CI](https://github.com/rafaelfelipeac/repo-explorer/actions/workflows/android.yml/badge.svg)](https://github.com/rafaelfelipeac/repo-explorer/actions/workflows/android.yml)
[![iOS CI](https://github.com/rafaelfelipeac/repo-explorer/actions/workflows/ios.yml/badge.svg)](https://github.com/rafaelfelipeac/repo-explorer/actions/workflows/ios.yml)

The Android app provides the reviewed reference for product behavior. The iOS app is built incrementally, using the same requirements to understand Swift, SwiftUI, and Apple-platform conventions through a familiar application. Both implementations are independent: they share specifications and documentation, while each platform owns its code, dependencies, build, and tests.

## The app

Repo Explorer lets you search public GitHub repositories, inspect their details, and save favorites for offline access. The product includes pagination, sorting, language filtering, theme preferences, and explicit loading and error states. It uses the public GitHub REST API without authentication or a custom backend.

| Platform | Current status |
| --- | --- |
| Android | Search, pagination, sorting, language filtering, details, offline favorites, and persisted theme settings are implemented. |
| iOS | Live GitHub search with pagination, sorting, language filtering, ID-based Details, persistent offline favorites, shared favorite controls, independent tab navigation, and persisted appearance settings. |

The [roadmap](docs/roadmap.md) separates what is implemented from what comes next. The [shared acceptance criteria](specs/acceptance-criteria.md) define the target behavior for both apps.

## Screenshots

### Android

| Search | Repository details | Favorites | Settings |
| --- | --- | --- | --- |
| <img src="docs/screenshots/android/search.png" alt="Android search results for jetpack compose" width="200"> | <img src="docs/screenshots/android/details.png" alt="Android repository details for compose-samples" width="200"> | <img src="docs/screenshots/android/favorites.png" alt="Android saved repositories in Favorites" width="200"> | <img src="docs/screenshots/android/settings.png" alt="Android theme settings with Dark selected" width="200"> |

### iOS

| Search | Repository details | Favorites | Settings |
| --- | --- | --- | --- |
| <img src="docs/screenshots/ios/search.png" alt="iOS repository search results" width="200"> | <img src="docs/screenshots/ios/details.png" alt="iOS repository details" width="200"> | <img src="docs/screenshots/ios/favorites.png" alt="iOS saved repositories in Favorites" width="200"> | <img src="docs/screenshots/ios/settings.png" alt="iOS appearance settings" width="200"> |

The iOS screenshots use the local sample catalog on an iPhone 17 simulator. They show the native tab layout, repository cards, Details navigation, saved favorites, and System, Light, or Dark appearance choices.

## From Android to iOS

The goal is to understand native iOS development by building and reviewing a real app. Familiar Android concepts provide a starting point; each increment explains where the platforms differ, especially around state ownership, lifecycle, concurrency, and persistence.

| Area | Android reference | iOS direction |
| --- | --- | --- |
| UI | Jetpack Compose | SwiftUI |
| Presentation state | ViewModel, StateFlow, unidirectional data flow | Observable ViewModels, SwiftUI state ownership |
| Concurrency | Coroutines and structured cancellation | Swift Concurrency, actor isolation, and cancellation |
| Networking | Retrofit, OkHttp, and serialization | URLSession and Codable |
| Persistence | Room and Preferences DataStore | SwiftData and an atomic appearance preference file |
| Navigation | Navigation Compose | NavigationStack |
| Dependency construction | Koin | Constructor injection and an app composition root |
| Testing | JUnit, MockWebServer, and Compose UI tests | Swift Testing and XCTest UI automation |

These are comparison points, not interchangeable APIs. iOS follows native patterns when they express the behavior more clearly. The iOS column describes the agreed direction; the status table above tracks what exists today.

Work proceeds in small increments: discuss the behavior and tradeoffs, agree on the scope, implement and test it, then review the result before continuing. Concepts are introduced alongside the feature that needs them.

## Run locally

```sh
git clone https://github.com/rafaelfelipeac/repo-explorer.git
cd repo-explorer
```

**iOS:** Open `ios/RepoExplorer.xcodeproj` in Xcode 27.0, select the **RepoExplorer** scheme and **iPhone 17 (iOS 27.0)** simulator, and run. The app targets iOS 18.0 or newer. Simulator validation requires no signing credentials. See the [iOS setup guide](docs/development/ios-setup.md) for the pinned toolchain and build/test commands.

**Android:** Open `android/` in Android Studio. The project uses JDK 17 and Android SDK 36, with a minimum SDK of 26. See the [Android setup guide](docs/development/android-setup.md) for build, test, and run instructions.

## Repository structure

| Path | Contents |
| --- | --- |
| [`android/`](android/) | Native Kotlin/Compose reference app and its tests |
| [`ios/`](ios/) | Native Swift/SwiftUI app and its test targets |
| [`specs/`](specs/) | Shared product requirements, behavior, API expectations, and acceptance criteria |
| [`docs/architecture/`](docs/architecture/) | Platform architecture and ownership decisions |
| [`docs/decisions/`](docs/decisions/) | Architecture Decision Records and their tradeoffs |
| [`docs/development/`](docs/development/) | Toolchain, setup, and CI instructions |
| [`.github/workflows/`](.github/workflows/) | Independent Android and iOS validation workflows |

## Documentation and contributions

Start with the [documentation index](docs/README.md) and [roadmap](docs/roadmap.md). For implementation details, see the [Android architecture](docs/architecture/android.md), [iOS architecture](docs/architecture/ios.md), and [CI guide](docs/development/ci-cd.md).

Contributions should stay small, preserve the shared product behavior, and document consequential decisions. See [CONTRIBUTING.md](CONTRIBUTING.md); coding agents also follow [AGENTS.md](AGENTS.md).

## License

Licensed under the [MIT License](LICENSE).
