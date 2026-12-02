import Foundation

struct SearchUiState: Equatable {
    var query = ""
    var queryRequired = false
    var status = SearchStatus.idle

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var retryAllowedAt: Date? {
        guard case .failure(_, .rateLimited(let date)) = status else { return nil }
        return date
    }

    var isSubmittingDraft: Bool {
        status == .loading(query: trimmedQuery)
    }
}

enum SearchStatus: Equatable {
    case idle
    case loading(query: String)
    case results(query: String, repositories: [RepositorySummary], incomplete: Bool = false)
    case empty(query: String, incomplete: Bool = false)
    case failure(query: String, failure: RepositoryFailure)
}
