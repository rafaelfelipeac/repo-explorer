# Repo Explorer for Android

This directory will contain the independent native Android reference implementation. No Android project or feature code exists yet.

## Planned stack

Kotlin, Jetpack Compose, lightweight MVI/UDF, Coroutines and StateFlow, Koin, Retrofit/OkHttp, Room, Navigation Compose, Coil, JUnit, MockK, Gradle Kotlin DSL, and a version catalog.

The initial module structure should remain small. Start with an application module and organize presentation, domain, and data boundaries in packages; split Gradle modules only when a demonstrated build, ownership, or dependency boundary justifies it.

Before implementation, read the shared specifications and [Android architecture direction](../docs/architecture/android.md). Setup instructions will be finalized when the project is initialized.
