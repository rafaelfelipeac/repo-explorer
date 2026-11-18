# Repo Explorer for Android

This directory contains the independent native Android project. The current build searches public GitHub repositories by keyword and loads more results as the user scrolls. It displays repository names, owners, descriptions, languages, and stars where available, with feedback for empty results, network and API errors, and rate limits.

Sort by best match, most stars, or recently updated, and optionally enter a programming language. Search restarts at page one when you change either control. Clear the language field and apply to search all languages.

Tap a search result for more metadata and a link to the repository on GitHub. Back returns to the same results and scroll position.

Use the Details screen to save or remove a repository. The Favorites tab opens saved snapshots even after an offline restart.

## Stack

Kotlin, Jetpack Compose, lightweight MVI/UDF, Coroutines and StateFlow, Koin, Retrofit/OkHttp, Room and Navigation Compose. The project uses JUnit, coroutine test utilities, MockWebServer, and Compose UI tests. Gradle Kotlin DSL and a version catalog configure the build.

The app uses one Gradle module with packages for presentation, domain, and data.

Use the [Android setup guide](../docs/development/android-setup.md) for local commands. Read the shared specifications and [Android architecture direction](../docs/architecture/android.md) before implementing product behavior.
