# Repo Explorer — Product Requirements (Draft)

## Purpose

Repo Explorer is a native application for discovering and saving public GitHub repositories, implemented independently on Android and iOS. Its focused feature set provides a concrete reference for studying native iOS development from an Android developer's perspective.

## Users and goals

A user wants to find repositories by keyword, assess relevant metadata, inspect details, open the canonical GitHub page, and retain selected repositories for offline reference.

## In scope

- Keyword search through the public GitHub REST API.
- Result metadata: repository name, owner, description, primary language, and star count.
- Details including stars, forks, repository URL, and relevant available metadata.
- Paginated result loading.
- Sorting by stars or recent update, subject to API behavior.
- Filtering by programming language.
- Local add/remove favorites and a dedicated favorites view.
- Offline access to persisted favorite metadata.
- Loading, empty, malformed-response, connectivity, timeout, API, and rate-limit states.
- Native platform navigation and automated tests for important behavior.
- A Settings screen with a persistent System default, Light, or Dark theme choice.

## Out of scope for the initial product

Authentication, private repositories, a custom backend, cross-device sync, social features, analytics, crash reporting, app-store publishing, and shared runtime code.

## Success criteria

- Both native applications satisfy the same approved acceptance criteria.
- Each implementation is idiomatic, testable, and independently buildable.
- A user can complete search-to-detail and favorite/offline flows with understandable feedback.
- The repository contains no secrets and documents unauthenticated API constraints.

## Constraints and assumptions

- Requests are unauthenticated initially and therefore subject to GitHub's lower rate limits.
- Favorite records are snapshots; refreshing them requires network access and is not guaranteed in the initial scope.
- Platform setup guides define minimum OS versions. The iOS foundation targets iOS 18.0 with native scalable text and an English baseline; broader accessibility audits and localization remain open.
