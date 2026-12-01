# Repo Explorer for Android

This is the Android reference implementation of Repo Explorer. Its behavior and tests provide concrete comparison points for the incremental iOS app; both platforms follow the same shared specifications.

The current build searches public GitHub repositories by keyword and loads more results as the user scrolls. It displays repository names, owners, descriptions, languages, and stars where available, with feedback for empty results, network and API errors, and rate limits.

The Search button appears between the keyword field and the filters. Sort by best match, most stars, or recently updated, and optionally enter a programming language. Search restarts at page one when you change either control. Clear the language field and apply to search all languages.

Tap a search result to request its details from GitHub by repository ID. Loading and errors appear on Details, with retry for recoverable failures. Back returns to the same results and scroll position.

Use the star on a repository card or in the Details toolbar to save or remove a repository. The Favorites tab lists saved snapshots after an offline restart. Opening one attempts GitHub first and displays the saved copy when connectivity or a timeout prevents loading.

Open Settings from the main toolbar to select System default, Light, or Dark. The app saves your choice locally and applies it across all screens and restarts.

## Stack

Kotlin, Jetpack Compose, lightweight MVI/UDF, Coroutines and StateFlow, Koin, Retrofit/OkHttp, Room, Preferences DataStore, and Navigation Compose. The project uses JUnit, coroutine test utilities, MockWebServer, and Compose UI tests. Gradle Kotlin DSL and a version catalog configure the build.

The app uses one Gradle module with packages for presentation, domain, and data.

Use the [Android setup guide](../docs/development/android-setup.md) for local commands. Read the shared specifications and [Android architecture direction](../docs/architecture/android.md) before implementing product behavior.
