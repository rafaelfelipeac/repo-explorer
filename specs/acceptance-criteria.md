# Acceptance Criteria (Draft)

These criteria apply independently to Android and iOS unless marked as a repository-level criterion.

## Search and results

- Given a valid keyword, when search succeeds, then the first page shows the expected repository metadata.
- Given blank input, when search is submitted, then no request is made and validation feedback is shown.
- Given no matching repositories, when the request succeeds, then an empty state is shown.
- Given an active request, then progress is visible and duplicate submissions do not create conflicting visible state.
- Given a newer query, when an older request completes later, then the older response does not replace current results.

## Pagination, sorting, and filtering

- Given more results, when the load threshold is reached, then exactly one next-page request is started.
- Given a next-page error, then existing results remain and that page can be retried.
- Given the last page, then no additional request is made.
- Given a changed sort or language filter, then results restart at page one with the new parameters.
- Returned duplicate IDs appear only once.

## Details and navigation

- Selecting a result or favorite opens Details using only the repository ID and starts a GitHub request.
- Loading and request errors are visible, and retry requests the same repository ID.
- A late response cannot update a Details destination after its ViewModel is cleared.
- A connectivity or timeout failure shows a labeled saved favorite snapshot when available.
- An unavailable repository shows a not-found state.
- Details display all required metadata and tolerate absent optional values.
- Opening GitHub uses a validated canonical URL and the native external URL flow.
- Native back navigation returns to the prior destination and preserves its results and scroll position.

## Favorites and offline behavior

- Adding a favorite persists it by repository ID and updates visible favorite state.
- Saving from a search result updates its star and the Favorites list without opening Details.
- Removing from a favorite list item removes that item and clears its search result star.
- The Details toolbar provides a back arrow and favorite star with accessible labels.
- A pending favorite write disables repeat taps, and a failed write preserves its previous state and reports an error.
- Favorites survive application restart.
- With no network, persisted favorites remain viewable.
- A persistence failure is reported and does not claim a write succeeded.
- With no favorites, a helpful empty state is displayed.

## Settings and theme

- The main toolbar provides an accessible Settings icon.
- Settings back navigation restores the previous destination, including the search draft and list position.
- System default follows device appearance changes, while Light and Dark override them.
- A selected theme applies throughout the app and survives a restart.
- A failed save retains the previously confirmed selection and displays feedback.
- A failed read offers retry and prevents writes until settings are available.

## Errors and quality

- Offline, timeout, rate-limit, API, decoding, and unexpected errors produce distinct safe feedback where actionable.
- Retrying a recoverable failure can reach a successful state.
- Automated tests cover primary business rules and representative failures.
- UI work is accessible, does not block the main thread, and contains no embedded secret.

## Repository-level completion

- Android and iOS build and test independently in their own CI workflows after initialization.
- Shared behavior matches the approved specifications.
- Architecture and setup documentation reflect the implementation.
- No personal learning notes, credentials, or proprietary information are committed.
