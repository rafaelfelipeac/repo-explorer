# Android Development Setup

Open `android/` as a standalone Gradle project in Android Studio. Use JDK 17, Android SDK Platform 36, and Android SDK Build-Tools 35.0.0. Set `ANDROID_HOME` to your SDK directory or let Android Studio generate an untracked `local.properties` with `sdk.dir`.

The project pins Gradle 8.13 through the Wrapper, AGP 8.13.2 and Kotlin 2.3.20 through the version catalog, and Compose libraries through BOM 2026.01.01. The initial minimum SDK is 26 and the target SDK is 36. The application ID is `com.rafaelfelipeac.repoexplorer`.

From `android/`, build the debug APK and run the JVM tests and Android lint:

```sh
./gradlew :app:assembleDebug :app:testDebugUnitTest :app:lintDebug
```

Start an API 34 emulator or connect a device running API 26 or higher. Run the instrumented UI and Room persistence tests:

```sh
./gradlew :app:connectedDebugAndroidTest
```

To install the APK without running tests, use `./gradlew :app:installDebug`. The APK is at `app/build/outputs/apk/debug/app-debug.apk`. The debug build uses Android's standard debug signing.

To try a real search, run the app on a device with internet access, enter a keyword such as `jetpack compose`, and submit it. Try Most stars, then apply a language such as Kotlin and confirm the results reload. Scroll to load more results, open a result, then go back to check the original list position. Save a result, turn off connectivity, relaunch the app, and open it from Favorites. Automated tests use controlled responses and run without querying GitHub.
