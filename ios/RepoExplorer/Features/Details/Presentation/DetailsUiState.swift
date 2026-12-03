import Foundation

enum DetailsUiState: Equatable {
    case loading
    case loaded(RepositorySummary)
    case notFound
    case failure(RepositoryFailure)

    var retryAllowedAt: Date? {
        guard case .failure(.rateLimited(let date)) = self else { return nil }

        return date
    }

    var canRetry: Bool {
        guard case .failure(let failure) = self else { return false }

        if case .http(let status) = failure { return status >= 500 }

        return true
    }
}
