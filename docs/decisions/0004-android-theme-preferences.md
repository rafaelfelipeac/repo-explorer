# ADR 0004 — Android Theme Preferences

## Status

Accepted on 2026-11-18.

## Context

Settings demonstrates the flow from a user selection through a ViewModel and repository to local persistence, with the resulting state applied to the entire application.

## Decision

Use Preferences DataStore 1.3.0 for the theme preference. Koin supplies one repository backed by a single DataStore instance named settings. Persist System, Light, or Dark under the theme key. Missing and unrecognized values use System.

The activity-scoped Settings ViewModel exposes read, save, and failure states. MainActivity applies its confirmed theme through RepoExplorerTheme. System uses the device appearance. Light and Dark override it. Settings can be opened from the main toolbar on Search and Favorites, and back returns to the originating destination.

The selected radio option and global theme derive from observed persisted data. During a save, additional selections are disabled. A failed write retains the last confirmed theme and exposes retry feedback. A failed read offers retry and disables theme changes.

## Consequences

The preference survives app restart and remains independent of favorite snapshots. Theme changes preserve the navigation stack and current search state. No database migration is required because the setting uses a new DataStore file.

## Alternatives considered

Room remains suitable for repository snapshots. Preferences DataStore provides asynchronous, transactional storage for this small preference.
