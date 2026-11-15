# iOS Architecture Direction

The iOS application is the primary learning vehicle and will be implemented incrementally. It preserves unidirectional state principles while using native Swift patterns rather than copying Android MVI literally.

## Planned flow

SwiftUI views render observable, externally read-only state and send actions to `@MainActor` ViewModels. ViewModels coordinate asynchronous use cases or repository calls using structured concurrency and cancellation. Protocols define only meaningful substitution boundaries. Repository implementations map URLSession/Codable data and SwiftData persistence into domain models.

A composition root constructs concrete dependencies and injects them through initializers. Dependency ownership and lifecycle remain explicit; no DI framework is planned.

## Boundaries

- **Presentation:** SwiftUI views, NavigationStack routes, observable ViewModels, UI state.
- **Domain:** value-oriented models, error vocabulary, repository protocols, justified use cases.
- **Data:** API request/response models, mappers, URLSession client, SwiftData models, repositories.

Actor isolation, `Sendable` conformance, cancellation, value/reference semantics, and ARC ownership must be considered as the project evolves. Avoid protocol-per-type or layers that merely forward calls.

Project/target structure, deployment target, Observation compatibility, and testing framework split remain open until Milestone 1.
