import Foundation

struct SearchUiState: Equatable {
    var query = ""
    var queryRequired = false
    var options = SearchOptions()
    var status = SearchStatus.idle
    var generation = 0

    var draftRequest: SearchRequest { SearchRequest(keyword: query, options: options) }
    var trimmedQuery: String { draftRequest.keyword }
    var isSubmittingDraft: Bool { status == .loading(request: draftRequest) }

    var retryAllowedAt: Date? {
        let failure: RepositoryFailure?

        switch status {
        case .failure(_, let error): failure = error
        case .results(let results):
            if case .failure(_, let error) = results.pagination {
                failure = error
            } else {
                failure = nil
            }
        default: failure = nil
        }

        guard let failure, case .rateLimited(let date) = failure else { return nil }

        return date
    }

    var nextPageRequest: SearchPageRequest? {
        guard case .results(let results) = status,
            case .available(let page) = results.pagination
        else { return nil }

        return SearchPageRequest(generation: generation, request: results.request, page: page)
    }
}

enum SearchStatus: Equatable {
    case idle
    case loading(request: SearchRequest)
    case results(SearchResults)
    case empty(request: SearchRequest, incomplete: Bool = false)
    case failure(request: SearchRequest, failure: RepositoryFailure)

    var request: SearchRequest? {
        switch self {
        case .idle: nil
        case .loading(let request), .empty(let request, _), .failure(let request, _): request
        case .results(let results): results.request
        }
    }
}

struct SearchResults: Equatable {
    let request: SearchRequest
    var repositories: [RepositorySummary]
    var incomplete = false
    var pagination = SearchPagination.end
}

enum SearchPagination: Equatable {
    case available(page: Int)
    case loading(page: Int)
    case failure(page: Int, failure: RepositoryFailure)
    case end
    case limitReached
}

struct SearchPageRequest: Equatable, Sendable {
    let generation: Int
    let request: SearchRequest
    let page: Int
}
