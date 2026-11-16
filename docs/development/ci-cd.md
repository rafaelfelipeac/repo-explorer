# CI/CD

## Android

`.github/workflows/android.yml` runs on Ubuntu 24.04 with JDK 17. It configures Android SDK command-line tools, then installs Android SDK Platform 36 and Build-Tools 35.0.0. The Gradle setup action validates the Wrapper and caches build dependencies. The workflow builds the debug APK, runs JVM tests and Android lint, then runs instrumented UI and Room persistence tests on an API 34 x86_64 emulator. It retains the APK and available reports for seven days.

The workflow runs on pushes to `main` and pull requests that change `android/**`, `specs/**`, or the Android workflow. It also supports manual runs. The debug build uses Android's standard debug signing and requires no repository secrets.

## iOS

`.github/workflows/ios.yml` is a manual template until the native project exists. It exits with an explanation and provides no build or test result. At iOS Milestone 1, pin Xcode and a simulator destination, verify build and test commands from a clean checkout, then add platform and shared-specification path filters. Use simulator builds without signing credentials.

## Required checks

GitHub can leave a required check pending when path filters skip its workflow. If branch protection later requires Android CI on every pull request, change the trigger or use an always-running gate before making the check required.
