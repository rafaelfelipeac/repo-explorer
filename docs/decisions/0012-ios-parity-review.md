# ADR 0012 — iOS parity review

- Status: Implemented and reviewed
- Date: 2026-12-21

## Context

The iOS increments now cover the shared search, pagination, details, favorites, offline fallback, and appearance requirements. The remaining increment checks the acceptance criteria across the native entry points, lifecycle boundaries, accessibility labels, and automated validation.

## Review

| Area | Evidence |
| --- | --- |
| Search and results | `SearchFlowTests`, `PaginatedSearchTests`, `SearchViewModelTests`, and repository tests cover validation, loading, stale responses, errors, retries, paging, sorting, filtering, deduplication, and rate limits. |
| Details and navigation | `DetailsFlowTests`, `DetailsViewModelTests`, `OfflineDetailsTests`, and URL tests cover ID-based loading, cancellation, retry, not-found, canonical links, saved fallback, native Back, and state restoration. |
| Favorites and offline behavior | `FavoritesFlowTests`, `FavoritesViewModelTests`, and `SwiftDataFavoritesTests` cover shared stars, pending and failed writes, disk reopening, rollback, restart persistence, and offline Details. |
| Settings and appearance | `SettingsFlowTests`, `SettingsViewModelTests`, and `FileSettingsRepositoryTests` cover System, Light, and Dark, read and save failures, pending writes, tab navigation, and restart persistence. |
| Accessibility and scalable layout | The primary controls expose labels or values for Search, Favorites, Details, and Settings. Search options switch to a vertical layout at accessibility text sizes. `LaunchTests.testPrimaryControlsExposeAccessibleLabelsAndValues` protects the key labels and favorite values. |
| Quality and repository hygiene | Swift formatting, Debug and Release builds, the full iOS test suite, and the CI workflow validate independently. No credentials or non-public material are included. |

## Decision

The shared acceptance criteria are satisfied by the current iOS implementation. The English string catalog remains the supported localization baseline. Broader localization and a physical-device accessibility audit remain future work because they require product language decisions or device coverage beyond this increment.

## Consequences

The roadmap can close the parity increment with a repeatable evidence map. Future changes should extend the relevant feature tests and update this review when shared behavior changes.

## References

- [Shared acceptance criteria](../../specs/acceptance-criteria.md)
- [iOS setup and validation](../development/ios-setup.md)
