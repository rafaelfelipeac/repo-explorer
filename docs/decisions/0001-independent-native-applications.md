# ADR 0001: Independent Native Applications

- Status: Accepted
- Date: 2026-11-15

## Context

The project teaches iOS through comparison with a familiar Android implementation. Sharing runtime code would conceal platform conventions and couple build systems.

## Decision

Maintain one repository with independent Android and iOS applications. They share specifications and documentation only. Each platform owns its build, dependencies, architecture, persistence, and tests. Kotlin Multiplatform and other shared runtime layers are excluded.

## Consequences

Some logic is implemented twice, making comparisons explicit. CI can validate each platform independently. Behavioral drift must be controlled through shared acceptance criteria and review rather than shared code.

## Alternatives considered

- Separate repositories: stronger isolation but fragments specifications and comparison work.
- Shared runtime/domain code: reduces duplication but conflicts with the learning objective.
