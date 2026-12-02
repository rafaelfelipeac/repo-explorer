import Foundation

struct RepositorySummary: Identifiable, Equatable, Sendable {
    let id: Int64
    let name: String
    let owner: String
    let description: String?
    let language: String?
    let stars: Int
    let forks: Int
    let gitHubURL: URL?
    let updatedAt: Date?
}
