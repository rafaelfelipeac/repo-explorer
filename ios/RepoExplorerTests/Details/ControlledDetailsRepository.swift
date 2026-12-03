import Foundation

@testable import RepoExplorer

actor ControlledDetailsRepository: RepositoryDetailsLoading {
    private(set) var requests: [Int64] = []
    private(set) var cancelled: [Int64] = []
    private var pending: [Int: CheckedContinuation<RepositorySummary, any Error>] = [:]
    private var waiters: [(Int, CheckedContinuation<Void, Never>)] = []

    func load(repositoryID: Int64) async throws -> RepositorySummary {
        let index = requests.count
        requests.append(repositoryID)
        defer { if Task.isCancelled { cancelled.append(repositoryID) } }
        return try await withCheckedThrowingContinuation { continuation in
            pending[index] = continuation
            let ready = waiters.filter { $0.0 <= requests.count }
            waiters.removeAll { $0.0 <= requests.count }
            for (_, waiter) in ready { waiter.resume() }
        }
    }

    func waitForRequests(_ count: Int) async {
        guard requests.count < count else { return }

        await withCheckedContinuation { waiters.append((count, $0)) }
    }

    func succeed(_ index: Int, with item: RepositorySummary) {
        pending.removeValue(forKey: index)!.resume(returning: item)
    }

    func fail(_ index: Int, with error: any Error) {
        pending.removeValue(forKey: index)!.resume(throwing: error)
    }
}

enum DetailsFixtures {
    static let item = RepositorySummary(
        id: 123, name: "swift-example", owner: "example",
        description: "Repository metadata.", language: "Swift", stars: 42, forks: 3,
        gitHubURL: URL(string: "https://github.com/example/swift-example"),
        updatedAt: Date(timeIntervalSince1970: 1_800_000_000))
}
