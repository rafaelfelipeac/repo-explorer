# iOS Development Setup

## Supported baseline

| Component | Version / choice |
| --- | --- |
| Host | macOS 26.6 or newer compatible with Xcode 27.0; locally validated on 26.7 |
| Xcode | 27.0, build `27A266a` |
| Swift | Bundled Swift 6.4 compiler, Swift 6 language mode |
| Deployment target | iOS 18.0 |
| Primary simulator | iPhone 17, iOS 27.0 |
| Additional local compatibility check | iPhone 16, iOS 18.3.1 |
| Project / scheme | `ios/RepoExplorer.xcodeproj` / `RepoExplorer` |
| App identifier | `com.rafaelfelipeac.repoexplorer` |

Apple lists Xcode compatibility in its [system requirements](https://developer.apple.com/xcode/system-requirements). The primary simulator is the reproducible CI baseline; the additional local runtime is a compatibility check, not a claim that every supported OS version has been tested.

Install Xcode and the primary iOS simulator runtime through Xcode Settings. Select Xcode under Settings > Locations > Command Line Tools, or set `DEVELOPER_DIR` in the shell to that Xcode installation's `Contents/Developer` directory. Verify:

```sh
xcodebuild -version
xcrun swift --version
xcrun simctl list devices available
```

The project is committed directly. No project generator, CocoaPods, Carthage, or external Swift package is required. No `Package.resolved` exists because there are no external dependencies. Future packages must use Swift Package Manager and commit the app's resolution lockfile.

## Run in Xcode

Open `ios/RepoExplorer.xcodeproj`, select the **RepoExplorer** scheme and the **iPhone 17 (iOS 27.0)** simulator, and use Product > Run. Product > Test runs the shared scheme's test targets. Search follows system appearance and Dynamic Type, and supports portrait and both landscape orientations. Normal launches search GitHub and require internet access; automated tests inject controlled responses and run offline.

No development team, Apple account, provisioning profile, or API token is needed for the simulator app. Live search requires internet access; GitHub may enforce rate limits shared by the originating IP address. Physical-device signing and distribution are outside Increment 1; configure a personal team locally if physical-device work is later requested.

## Command-line validation

Run from the repository root. These are the same build/test actions and settings used by CI. Use a fresh result-bundle path for each run; Xcode refuses to overwrite an existing `.xcresult` bundle.

```sh
xcrun swift-format lint --strict --recursive ios/RepoExplorer ios/RepoExplorerTests ios/RepoExplorerUITests

xcodebuild \
  -project ios/RepoExplorer.xcodeproj \
  -scheme RepoExplorer \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath ios/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build-for-testing

mkdir -p ios/TestResults
xcodebuild \
  -project ios/RepoExplorer.xcodeproj \
  -scheme RepoExplorer \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -derivedDataPath ios/DerivedData \
  -resultBundlePath ios/TestResults/Primary.xcresult \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO \
  test-without-building

xcodebuild \
  -project ios/RepoExplorer.xcodeproj \
  -scheme RepoExplorer \
  -configuration Release \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath ios/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build
```

`RepoExplorerTests` runs Swift Testing coverage for Search and Details ViewModels, repositories, shared networking, metadata, and canonical URL validation through intercepted URLSession requests. A controlled fake explicitly releases requests, so loading, cancellation, and stale-response tests do not depend on timed sleeps. `RepoExplorerUITests` verifies validation, button/keyboard submission, empty results, retry with an edited draft, incomplete results including empty responses, rate-limit controls, omitted optional metadata, and rotation with screenshot attachments. Network tests use per-test URLProtocol fixtures; cooldown tests advance an injected clock rather than waiting for real deadlines.

UI tests use Debug-only launch arguments: `--ui-test-search-sample` for the catalog, `--ui-test-search-retry` for connectivity failure then recovery, `--ui-test-search-incomplete` for partial results, `--ui-test-search-rate-limit`, and `--ui-test-search-rate-limit-expiry` for cooldown feedback and recovery at the deadline. Specific scenarios take precedence over the sample flag. Normal runs use GitHub; Release excludes these branches. UI tests set English explicitly for localized text assertions. Automated tests make no live GitHub requests; separate manual Search/Details smoke checks validate external integration without making CI depend on network availability or quotas. Details UI tests also cover fresh destination loads, retry, not-found/loading, cooldown, rejected link opening, and returning to the same search draft, results, and scroll position.

Details scenarios use `--ui-test-details=retry`, `notFound`, `slow`, `rateLimit`, `invalidURL`, `openURLFailure`, or `many`, alongside `--ui-test-search-sample`. The `many` fixture returns 30 rows and would erase them on a second search, detecting accidental refetch on Back. The rejected-opening scenario injects a discarded OpenURLAction, exercising error feedback without launching another app. Release excludes these scenario branches.

Pagination scenarios use `--ui-test-search-pages=normal`, `retry`, `rate`, or `limit`, alongside the sample flag. They use small, overlapping fixture pages to exercise scrolling without a long test; real HTTP pages remain 30 items. Tests cover page retry with retained rows, deduplication, loaded-page preservation on Back, options applied to the submitted keyword with an edited draft, language validation/cancel/clear, pre-search sort selection, cooldown, and cap feedback. These fixtures and their Details implementation are Debug-only.

Favorites normally use a disk-backed SwiftData store, opened lazily with retryable failure handling. Tests use isolated storage and never erase normal app favorites. Swift Testing covers a temporary disk store reopened through a new repository, immutable snapshots, ID/time ordering, duplicate writes, and actual save failures against a read-only store followed by rollback verification. Controlled streams exercise both observation-before-write-completion and completion-before-observation.

Every UI-test launch argument selects isolated Favorites storage. `--ui-test-favorites=readFailure`, `writeFailure`, or `slowWrite` exercises initial read retry, first save/removal failures, or an eight-second pending write. `--ui-test-favorites-store=<UUID>` selects a separate disk store for restart tests; `--ui-test-favorites-reset` resets only that test identity and must be omitted on the relaunch that checks persistence. `--ui-test-details=offline` fails with connectivity to exercise saved fallback; `resume` suspends the first Details load so tab cancellation/re-entry is observable. `--ui-test-search-delayed` delays a single sample search and rejects a second fetch, detecting cancellation/refetch on tab changes. The scenario branches are excluded from Release. Favorites UI tests also cover independent tab history, loaded-page position, shared stars, failed removals, and persisted removal after offline restart.

Settings uses an independent appearance file in Application Support. Swift Testing exercises a temporary file reopened through a fresh repository, invalid data, write failures, and pending saves. UI tests inject initial read or write failures with `--ui-test-settings=readFailure` and `--ui-test-settings=writeFailure`. `--ui-test-settings-store=<UUID>` selects a separate disk file for restart tests. Other UI-test launches use in-memory appearance settings.

The parity flow in `LaunchTests` checks accessible labels and values for Search, Favorites, Details, and Settings. The shared evidence map is recorded in [ADR 0012](../decisions/0012-ios-parity-review.md). The supported localization baseline remains English, with broader localization and physical-device accessibility review still open.

To apply formatting rather than just check it:

```sh
xcrun swift-format format --in-place --recursive ios/RepoExplorer ios/RepoExplorerTests ios/RepoExplorerUITests
```

The formatter discovers `ios/.swift-format` from the source files. Its version follows the pinned Xcode installation. Swift compiler warnings are errors; the Xcode App Intents metadata tool may emit a noncompiler warning that extraction was skipped because this app has no App Intents dependency.

## Appearance, text size, and compatibility checks

Boot the selected simulator, then set its system configuration using its device ID from `simctl list`. Run the UI test command with a new result path to validate each configuration. For an already booted simulator:

```sh
xcrun simctl ui booted appearance dark
xcrun simctl ui booted content_size accessibility-extra-extra-extra-large
```

Review the portrait and landscape screenshot attachments in the result bundle; the screen scrolls when text no longer fits. Restore normal simulator settings afterward:

```sh
xcrun simctl ui booted appearance light
xcrun simctl ui booted content_size large
```

The runtime is labeled iOS 18.3 in Simulator, but Xcode reports its destination version as 18.3.1. For the additional local compatibility check, run the build and test actions with destination `platform=iOS Simulator,name=iPhone 16,OS=18.3.1`, its own result path, and the same derived-data directory. That runtime is not required on CI. Generated `DerivedData`, test reports, and user-specific Xcode workspace state are ignored by Git.
