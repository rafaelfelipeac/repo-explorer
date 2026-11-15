# GitHub API Contract (Draft)

## Service

- Base URL: `https://api.github.com`
- Initial endpoint: `GET /search/repositories`
- Authentication: none in the initial version
- Media type: `Accept: application/vnd.github+json`
- API version header: `X-GitHub-Api-Version` value to be pinned when networking is implemented
- User agent: each application must send a stable, public-safe identifier if required by GitHub

Implementation must verify these details against current official GitHub documentation before coding.

## Search request

| Parameter | Required | Planned use |
| --- | --- | --- |
| `q` | yes | Encoded keyword plus optional `language:<language>` qualifier |
| `sort` | no | `stars` or `updated`; omit for best match |
| `order` | no | `desc` for supported explicit sorts |
| `per_page` | no | Fixed client page size, initially proposed as 30 |
| `page` | no | One-based page index |

Do not concatenate untrusted text into a raw URL. Use the platform's URL/query construction APIs.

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
| `html_url` | canonical web URL | validate before opening |
| `updated_at` | last update time | ISO-8601 timestamp |

Unknown fields must be ignored. Missing or invalid required fields produce a decoding/data error rather than invented values. Nullable optional fields must be supported.

## HTTP and transport behavior

- `200`: decode the search response.
- `403` or `429`: treat as rate limiting when headers/body indicate it; otherwise map as an API authorization/limit failure.
- Other `4xx`: map to a client/API error with safe user messaging.
- `5xx`: map to a temporary server error and permit retry.
- Connectivity and timeout failures retain distinct categories.
- Cancellation is not presented as a user-facing failure.

Read rate-limit metadata such as `X-RateLimit-Remaining` and `X-RateLimit-Reset` when present. Do not hard-code a limit because GitHub policies can change. Avoid automatic aggressive retry; respect server signals and use bounded retry only where explicitly designed.

## Pagination constraints

GitHub repository search may cap accessible results and can report incomplete results. The UI must not promise access to every value in `total_count`. Stop loading on an empty/short page, API limit, or documented search cap, and explain limitations when they affect the user.

## Persistence contract

Favorites store a domain snapshot keyed by repository ID: name, owner, description, language, stars, forks, canonical URL, last-known update time, and local saved time. Schema evolution and refresh policy require an ADR when persistence is implemented.

## Security and privacy

Never log tokens or full sensitive headers. No token is committed. If optional authenticated development is added later, use machine-local configuration and document setup without exposing values.
