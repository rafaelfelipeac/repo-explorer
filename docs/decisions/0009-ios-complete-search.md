# ADR 0009: iOS complete search

- Status: Accepted
- Date: 2026-12-02

## Context

Increment 5 completes Search with the Android reference behavior: pagination, sorting, language filtering, retained results on page failure, and navigation preservation. The editable draft may differ from the displayed search. GitHub search uses Link pagination, may return incomplete or overlapping results, and exposes at most 1,000 matches.

## Decision

Use a value SearchRequest containing the normalized submitted keyword and an options snapshot. RepositorySearch accepts that request and a page number. Best match omits explicit sorting; Most stars and Recently updated request descending order. A validated language becomes a quoted qualifier. Trim surrounding whitespace, treat blank as Any, and reject quotes, backslashes, and control characters. Names containing spaces, C++, and C# remain valid.

Before submission, option changes configure the next search. After submission, an option change restarts the submitted keyword at page 1 and preserves the editable draft. Explicit Search uses the draft and current options. Unchanged selections do not fetch.

Keep one ViewModel-owned task. Replacement requests cancel the previous work and advance a generation; result publication also checks task cancellation and request identity. Visibility callbacks carry the generation, request, and page so old callbacks cannot initiate work for a new search. Rows among the last four trigger prefetch only when actually visible and Search is visible. Root ownership remains unchanged when Details covers Search.

Keep pagination state inside loaded results: available, loading, failed with page/failure, end, or limit reached. Page failures retain rows and retry that exact request and page. Append in order, keep the first snapshot for duplicate IDs, and accumulate incomplete flags, including empty pages. There is no automatic retry after a failure or cooldown.

Request 30 items per HTTP page. Continue only for a full raw page with a Link next relation, rebuilding the next URL from the known endpoint. Stop for short/empty pages, absent next links, or 1,000 accessible results. Page 34 contributes at most 10 rows; when the total exceeds 1,000, explain the cap. Duplicate removal must not make a full raw page look short.

Use a native Menu/Picker for sort and a native language sheet with local pending text, Apply, Cancel, keyboard Done, and inline validation. Swipe dismissal discards edits. Arrange option controls vertically at accessibility text sizes. A replacement search scrolls to controls; appending pages preserves position. Returning from Details preserves the draft, options, rows, and scroll position.

## Alternatives considered

- Reading the current text field for paging or retry would silently change the meaning of displayed results.
- Lazy row appearance can prefetch before a row is visible. Use the iOS 18 visibility callback instead.
- Replacing all results with a page error would lose useful rows and the user's position.
- A paging framework or generic request coordinator adds dependencies and abstractions before another feature needs them.
- A fixed language list would require maintaining GitHub's language catalog; validated free text supports names with spaces and punctuation.

## Consequences

Search state explicitly separates a draft, submitted request, and page progress. Both options and async results are reviewable without hidden mutable request configuration. Debug-only small overlapping pages exercise the UI deterministically; intercepted HTTP tests verify the real page size, headers, sorting, encoding, and cap. No dependency, persistence, or favorites work is introduced.

## References

- [Shared acceptance criteria](../../specs/acceptance-criteria.md)
- [Live-search decision](0007-ios-live-search.md)
- [Navigation ownership](0008-ios-details-and-navigation.md)
- [GitHub repository search](https://docs.github.com/en/rest/search/search#search-repositories)
- [GitHub pagination](https://docs.github.com/en/rest/using-the-rest-api/using-pagination-in-the-rest-api)
- [SwiftUI scroll visibility](https://developer.apple.com/documentation/swiftui/view/onscrollvisibilitychange(threshold:_:))
