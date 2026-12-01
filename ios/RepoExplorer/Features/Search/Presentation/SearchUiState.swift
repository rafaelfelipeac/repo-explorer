import Foundation

struct SearchUiState: Equatable {
    var query = ""
    var queryRequired = false
    var status = SearchStatus.idle

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isSubmittingDraft: Bool {
        status == .loading(query: trimmedQuery)
    }
}

enum SearchStatus: Equatable {
    case idle
    case loading(query: String)
    case results(query: String, repositories: [RepositorySummary])
    case empty(query: String)
    case failure(query: String, failure: SearchFailure)
}
