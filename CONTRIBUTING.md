# Contributing to Repo Explorer

Repo Explorer studies native iOS development from an Android developer's perspective. Changes should preserve the app's shared behavior, keep each implementation idiomatic, and make important decisions understandable to someone coming from Android.

1. Read the relevant [specifications](specs/) and platform architecture guide.
2. Discuss the scope and completion criteria before implementing an iOS increment.
3. Update shared specifications before intentionally changing cross-platform behavior.
4. Keep platform code, dependencies, build systems, and tests independent.
5. Add tests for meaningful behavior and failure paths.
6. Update setup and architecture documentation, and record consequential decisions as ADRs.
7. Run the applicable [Android](docs/development/android-setup.md) or [iOS](docs/development/ios-setup.md) checks.

Android changes follow the [feature packaging and Compose conventions](docs/architecture/android.md#package-boundaries). iOS changes follow the [architecture and ownership direction](docs/architecture/ios.md) and stay within the agreed increment. The [roadmap](docs/roadmap.md) describes the review process and upcoming work. Coding agents must also follow [AGENTS.md](AGENTS.md).

In Swift source and tests, separate logical steps with blank lines. Keep related statements and SwiftUI modifier chains together so validation, state changes, async work, and assertions are easy to follow.

Documentation should describe reproducible setup, implemented behavior, and architectural reasoning. Keep personal study notes, credentials, local environment files, generated build products, and proprietary material out of commits.
