# ADR 0011 — iOS appearance settings

- Status: Implemented, awaiting review

## Context

Increment 7 brings System default, Light, and Dark to iOS. The shared contract requires the preference to survive restart and surface storage failures. Both main tabs open Settings and return to their previous state.

## Decision

Push Settings on the originating native NavigationStack from the Search or Favorites toolbar. Scope the observable SettingsViewModel to RootView, which applies the confirmed choice with SwiftUI’s `preferredColorScheme`. A nil preference follows the device. Light and Dark set an explicit override.

Store one Codable appearance value in Application Support. The repository actor serializes file operations outside the UI actor. A missing file defaults to System. Other read errors are retryable. During a save, choices are disabled and the last confirmed appearance remains active. A failed save lets the user retry the requested choice.

## Alternatives considered

AppStorage provides a concise binding for UserDefaults. An explicit file repository gives the app throwing read and save operations for the failure states in the shared contract. Android’s activity-scoped SettingsViewModel and Preferences DataStore fill the corresponding roles.

## Consequences

A successful atomic replacement updates the selection and app appearance together. Appearance has an independent file, so adding the preference requires no SwiftData migration. The originating tab keeps its navigation and search state.

## References

- [Shared acceptance criteria](../../specs/acceptance-criteria.md#settings-and-theme)
- [Android theme preferences](0004-android-theme-preferences.md)
