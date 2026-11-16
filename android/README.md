# Repo Explorer for Android

This directory contains the independent native Android project. The current build searches the first page of public GitHub repositories by keyword. It displays repository names, owners, descriptions, languages, and stars where available, with feedback for empty results, network and API errors, and rate limits.

Tap a search result for more metadata and a link to the repository on GitHub. Back returns to the same results and scroll position.

Use the Details screen to save or remove a repository. The Favorites tab opens saved snapshots even after an offline restart.

## Planned stack

Kotlin, Jetpack Compose, lightweight MVI/UDF, Coroutines and StateFlow, Koin, Retrofit/OkHttp, Room, Navigation Compose, Coil, JUnit, MockK, Gradle Kotlin DSL, and a version catalog.

The initial module structure should remain small. Start with an application module and organize presentation, domain, and data boundaries in packages; split Gradle modules only when a demonstrated build, ownership, or dependency boundary justifies it.

Use the [Android setup guide](../docs/development/android-setup.md) for local commands. Read the shared specifications and [Android architecture direction](../docs/architecture/android.md) before implementing product behavior.
