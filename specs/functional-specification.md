# Repo Explorer — Functional Specification (Draft)

## Navigation model

The application exposes Search and Favorites as primary destinations. Repository Details is reached from either list and supports native back navigation. External repository URLs open through the platform's standard safe URL mechanism.

## Search

1. The user enters a non-blank keyword and submits it.
2. The application requests the first result page and shows a loading state without presenting stale results as current.
3. A successful non-empty response displays repository name, owner, description when present, primary language when present, and star count.
4. A successful empty response displays an explicit empty state.
5. A failure displays an understandable category and a retry action where retry is meaningful.
6. Starting a new query resets pagination state and replaces the previous query's results.

Whitespace-only input must not start a request. The UI should explain that a search term is required.

## Pagination

- The initial page uses a documented fixed page size.
- Approaching the end of loaded results requests the next page once.
- Initial-load and next-page progress are visually distinct.
- A next-page failure preserves existing items and offers retry.
- Pagination stops when the API indicates no further results or a returned page is shorter than the page size.
- Duplicate repository identifiers must not produce duplicate visible items.

## Sorting and filtering

- Supported sort choices are best match (API default), stars, and most recently updated.
- Direction follows documented GitHub API capabilities; the UI must not promise unsupported combinations.
- An optional language filter contributes a `language:<value>` qualifier to the query.
- Changing sort or language restarts the search at page one.
- User input used to build qualifiers must be encoded safely.

## Repository details

Details receive only a repository ID and request its metadata from GitHub on entry. Loading, retryable failures, rate limits, and unavailable repositories have explicit states. Saved favorite metadata remains available as a labeled fallback after connectivity or timeout failures.

Details show repository and owner names, description, language, stars, forks, and canonical URL. Optional metadata is omitted or represented consistently when absent. The favorite state is visible and can be toggled. Android provides a star in the Details toolbar and a back-arrow button for native back navigation. Invalid external URLs are not opened and produce safe feedback.

## Favorites

- Favoriting persists a repository snapshot locally using the stable GitHub repository ID as identity.
- Repeating add or remove operations is idempotent.
- Favorites are readable without network access and remain after app restart.
- A repository can be saved or removed with a star from a search result, favorite list item, or Details toolbar.
- Removing a favorite updates search, details, and favorites views consistently.
- The empty favorites state explains how to add items.
- A local persistence failure is surfaced without falsely changing the visible committed state.

## Settings and theme

A settings icon in the main toolbar opens Settings. Native back navigation returns to the previous destination and preserves its state.

Theme choices are System default, Light, and Dark. System default follows the device appearance and is the initial setting. An explicit Light or Dark choice overrides the device appearance throughout the app. A successful change is persisted locally and survives restart. Pending saves prevent duplicate changes. Failed reads offer retry, and failed saves retain the last confirmed theme and show feedback.

## Error behavior

The domain-facing error model distinguishes offline/connectivity, timeout, rate limit, general HTTP/API, decoding/malformed data, and unexpected failures. User messages remain actionable and do not expose stack traces or sensitive diagnostics. Rate-limit feedback should use reset information when available.

## State consistency

Late responses from superseded searches must not overwrite the latest query. Leaving a screen should cancel unnecessary work where practical. UI state is immutable or externally read-only, and one-time navigation/URL events are not replayed accidentally.

## Non-functional requirements

- Each platform uses native accessibility semantics and scalable text.
- Network and persistence work must not block the main UI thread.
- No secret is required for the default build.
- Tests cover query validation, state transitions, pagination, error mapping, favorites, and stale-response handling.
