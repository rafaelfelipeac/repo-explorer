# ADR 0003 — ID-based Repository Details

## Status

Accepted on 2026-11-18.

## Context

The learning project uses Details to demonstrate the complete path from navigation through a ViewModel and repository to an HTTP request and rendered state. The learner requested that Details receive a repository ID and fetch its own metadata.

## Decision

Navigate to Details with only a numeric repository ID. Each new destination creates a back-stack-scoped ViewModel, injected through Koin, and requests `GET /repositories/{repository_id}`. Retry uses that same ID. Shared networking code maps DTOs, validates canonical URLs, and categorizes errors for Search and Details.

This endpoint works for public, unauthenticated requests but is omitted from GitHub's published REST reference. Keep it inside the Details data implementation, and cover the request path and response mapping with MockWebServer tests.

After connectivity or timeout failures, an existing Room favorite snapshot may be displayed with an explicit saved-copy message. HTTP, rate-limit, and malformed-data failures show their error state. Successful Details fetches leave the persisted favorite snapshot intact. The Favorites ViewModel continues to coordinate writes and favorite state.

## Consequences

Opening Details consumes an additional GitHub API request and has its own loading and error states. The ViewModel can reload from a restored repository ID after process death. The prior `fromFavorites` navigation argument is removed, which changes the serialized Details destination signature.

GitHub's [documentation issue](https://github.com/github/docs/issues/45674) tracks the omitted ID lookup. The endpoint requires revalidation if GitHub changes its behavior. The offline fallback preserves access to saved favorite metadata.

## Alternatives considered

Reusing list snapshots avoids an extra request but does not provide the requested Details networking exercise. GitHub's documented `GET /repos/{owner}/{repo}` endpoint requires owner and repository names or an additional identifier-resolution step.
