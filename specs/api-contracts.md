# GitHub API Contract (Draft)

## Service

- Base URL: `https://api.github.com`
- Initial endpoint: `GET /search/repositories`
- Authentication: none in the initial version
- Media type: `Accept: application/vnd.github+json`
- API version header: `X-GitHub-Api-Version: 2026-03-10`
- User agent: a stable app identifier, currently `RepoExplorer-Android` on Android

References: [Repository search](https://docs.github.com/en/rest/search/search#search-repositories), [API versioning](https://docs.github.com/en/rest/about-the-rest-api/api-versions), and [Rate limits](https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api).

## Search request

| Parameter | Required | Use |
| --- | --- | --- |
| `q` | yes | Encoded keyword plus optional `language:"<language>"` qualifier |
| `sort` | no | `stars` or `updated`; omit for best match |
| `order` | no | `desc` for supported explicit sorts |
| `per_page` | no | Fixed client page size of 30 |
| `page` | no | One-based page index |

Use the platform's URL/query construction APIs. Android quotes the language value to preserve names with spaces and validates it before constructing the qualifier. Retrofit encodes the complete query parameter.

## Response mapping

The top-level response fields used are `total_count`, `incomplete_results`, and `items`. Each item maps at least:

| API field | Domain meaning | Notes |
| --- | --- | --- |
| `id` | stable repository ID | Favorite identity and de-duplication |
| `name` | repository name | required |
| `full_name` | owner/repository display name | required |
| `owner.login` | owner name | required for display |
| `description` | description | nullable |
| `language` | primary language | nullable |
| `stargazers_count` | star count | non-negative integer |
| `forks_count` | fork count | non-negative integer |
| `html_url` | canonical web URL | required field, validate before offering the link |
| `updated_at` | last update time | optional ISO-8601 timestamp |

Unknown fields must be ignored. Missing or invalid required fields produce a decoding/data error rather than invented values. Nullable optional fields must be supported.

Android maps search cards and Details responses through the same repository metadata mapper. An unusable URL suppresses the external link while leaving the repository metadata available. An incomplete result is labeled even when it has no items.

## Repository details request

Android requests `GET /repositories/{repository_id}` whenever a new Details destination opens. The numeric ID is its only navigation argument. The response must contain valid repository metadata and the requested ID. A missing repository produces a not-found state.

This ID endpoint accepts unauthenticated requests but is omitted from GitHub's public REST reference. Its behavior was verified with a public repository. The data implementation isolates this dependency. See [ADR 0003](../docs/decisions/0003-id-based-repository-details.md).

A connectivity or timeout failure may display an existing Room favorite snapshot with a saved-copy message and retry action. Other failures produce an error state. Successful network reads leave saved favorite snapshots intact.

## HTTP and transport behavior

- `200`: decode the search response.
- `403` or `429`: treat as rate limiting when headers/body indicate it; otherwise map as an API authorization/limit failure.
- Other `4xx`: map to a client/API error with safe user messaging.
- `5xx`: map to a temporary server error and permit retry.
- Connectivity and timeout failures retain distinct categories.
- Cancellation is not presented as a user-facing failure.

GitHub currently documents a separate limit of 10 unauthenticated search requests per minute. The client respects `Retry-After` and, when `X-RateLimit-Remaining` is zero, `X-RateLimit-Reset`. If GitHub signals a rate limit without a usable reset time, Android waits at least one minute before sending another search. Limits may change, so the app does not use a fixed request quota.

## Pagination constraints

GitHub repository search caps access at 1,000 results and can report incomplete results. The UI must not promise access to every value in `total_count`. Stop loading on an empty or short page, when the response has no next link, or when the search cap is reached. Android uses the `Link` header to detect another page and displays a message when the search cap prevents loading further results.

## Persistence contract

Favorites store a domain snapshot keyed by repository ID: name, owner, description, language, stars, forks, canonical URL, last-known update time, and local saved time. Repeated saves keep the existing snapshot. See [ADR 0002](../docs/decisions/0002-android-offline-favorites.md) for Android's schema and refresh policy.

## Security and privacy

Never log tokens or full sensitive headers. No token is committed. If optional authenticated development is added later, use machine-local configuration and document setup without exposing values.
