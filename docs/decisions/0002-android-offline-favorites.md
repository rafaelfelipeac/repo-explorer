# ADR 0002 — Android Offline Favorites

Status: Accepted

## Context

Favorites must be readable offline after an app restart. Details and the Favorites list need a consistent saved state, and the app works without an account or backend.

## Decision

Use Room to store a repository snapshot keyed by GitHub repository ID. Save operations insert only when an ID is absent, and removing an absent ID is harmless. Save time determines list order, with the ID as a tie-breaker. A favorite keeps its saved metadata until it is removed and saved again. Both screens use the same observable database state.

Keep the exported schema in `android/app/schemas/` and provide explicit migrations when the schema changes. Disable legacy app backups and exclude the database from Android 12+ cloud backups and Android-to-Android transfers.

## Consequences

Favorites and their Details screens work without the GitHub API. Counts and other metadata may become stale. Exports and future migrations must preserve the repository ID and saved metadata.

## Alternatives considered

- Store repository IDs only. Details would require network access after an offline restart.
- Store a collection in DataStore. SQLite directly supports uniqueness, ordered queries, and observable updates for the repository records.
