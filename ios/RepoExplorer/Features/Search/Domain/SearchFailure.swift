import Foundation

enum SearchFailure: Error, Equatable, Sendable {
    case connectivity
    case timeout
    case invalidResponse
    case http(status: Int)
    case rateLimited(retryAt: Date)
    case unexpected
}
