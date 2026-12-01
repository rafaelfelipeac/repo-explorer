# CI/CD

## Android

`.github/workflows/android.yml` runs on Ubuntu 24.04 with JDK 17. It configures Android SDK command-line tools, then installs Android SDK Platform 36 and Build-Tools 35.0.0. The Gradle setup action validates the Wrapper and caches build dependencies. The workflow builds the debug APK, runs JVM tests and Android lint, then runs instrumented UI and Room persistence tests on an API 34 x86_64 emulator. It retains the APK and available reports for seven days.

The workflow runs on pushes to `main` and pull requests that change `android/**`, `specs/**`, or the Android workflow. It also supports manual runs. The debug build uses Android's standard debug signing and requires no repository secrets.

## iOS

`.github/workflows/ios.yml` uses the `xcode-27` Apple Silicon runner and explicitly selects Xcode 27.0 (`27A266a`), rather than the image default. The [runner inventory](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) lists this installation and the iPhone 17 / iOS 27.0 simulator baseline.

The workflow checks Swift formatting, builds the Debug app and both test bundles, runs the shared scheme with UI-test parallelism disabled, and builds Release for the simulator. There are no external packages to restore and no signing secrets. `.xcresult` bundles, including launch/rotation screenshots, and available test logs are retained for seven days, including on test failure.

It runs manually and on pushes to `main` or pull requests affecting `ios/**`, `specs/**`, relevant iOS setup/architecture/CI guides, or the iOS workflow. The additional iOS 18.3.1 runtime check is local, not part of the hosted-runner baseline. Follow the [iOS setup guide](ios-setup.md) to run the same commands locally. Hosted results are available in the repository's [Actions tab](https://github.com/rafaelfelipeac/repo-explorer/actions).

## Required checks

GitHub can leave a required check pending when path filters skip its workflow. If branch protection later requires a platform CI check on every pull request, change the trigger or use an always-running gate before making the check required.
