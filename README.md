# Mobile Engineering Lab

Mobile Engineering Lab is a learning-focused monorepo containing two independent native implementations of **Repo Explorer**, an application for searching, inspecting, and bookmarking GitHub repositories.

The project is designed for an experienced Android engineer learning practical iOS development. Android serves as the functional reference; iOS is built incrementally to explore Swift, SwiftUI, Swift Concurrency, and Apple-platform conventions. Shared behavior is defined in [`specs/`](specs/), but no runtime code or build system is shared.

> Project status: Android supports paginated GitHub search with sorting and language filtering, repository details, offline favorites, and theme settings. iOS has a buildable SwiftUI foundation with launch/rotation testing; product features will be added one approved increment at a time.

## Repository map

| Path | Purpose |
| --- | --- |
| `android/` | Kotlin and Jetpack Compose app, JVM and instrumented tests, and platform notes |
| `ios/` | Independent Swift/SwiftUI app, test targets, and platform notes |
| `specs/` | Shared product behavior, API expectations, and acceptance criteria |
| `docs/architecture/` | Platform-specific architectural direction |
| `docs/decisions/` | Architecture Decision Records (ADRs) |
| `docs/development/` | Setup, CI, and contributor-facing development guidance |
| `.github/workflows/` | Independent Android and iOS validation workflows |

## Planned product

Repo Explorer will support repository search, details, paginated results, sorting and language filtering, local favorites, offline access to favorites, native navigation, and meaningful error states. It will use the public GitHub REST API without a custom backend or committed credentials.

See the [product requirements](specs/product-requirements.md), [functional specification](specs/functional-specification.md), [API contract](specs/api-contracts.md), and [acceptance criteria](specs/acceptance-criteria.md).

## Learning approach

- Android implementation may be AI-driven and becomes the reviewed reference implementation.
- iOS implementation proceeds one explicitly requested milestone at a time, with Android equivalents and native iOS concepts explained.
- Idiomatic platform solutions take precedence over artificial symmetry.
- Personal learning notes remain in the developer's external Obsidian vault and are never committed here.

The phased plan is in the [project roadmap](docs/roadmap.md). AI contributors must also follow [AGENTS.md](AGENTS.md).

## Getting started

Build and run either platform using its setup guide. The iOS foundation uses Xcode 27.0 and targets iOS 18.0 or newer.

- [Android setup](docs/development/android-setup.md)
- [iOS setup](docs/development/ios-setup.md)
- [CI/CD](docs/development/ci-cd.md)

## Contributing

Keep changes public-safe, update the shared specifications before intentionally changing cross-platform behavior, and maintain relevant documentation with implementation changes. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

No license has been selected yet. Until one is added, copyright law reserves all rights; see the open decisions in the roadmap.
