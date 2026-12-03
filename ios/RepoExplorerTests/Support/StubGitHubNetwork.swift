import Foundation

// One host and session per test: parallel tests never share a response handler.
final class StubGitHubNetwork: Sendable {
    enum Reply: Sendable {
        case http(Int, headers: [String: String] = [:], data: Data)
        case error(URLError.Code)
        case suspended
    }

    let session: URLSession
    let baseURL: URL
    let state: State
    private let host: String

    init(reply: @escaping @Sendable (URLRequest) -> Reply) {
        host = UUID().uuidString.lowercased() + ".example.test"
        baseURL = URL(string: "https://" + host)!
        state = State(reply: reply)
        StubGitHubURLProtocol.registry.insert(state, host: host)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubGitHubURLProtocol.self]
        session = URLSession(configuration: configuration)
    }

    deinit {
        session.invalidateAndCancel()
        StubGitHubURLProtocol.registry.remove(host: host)
    }

    // Mutable fixture storage is protected by this lock.
    final class State: @unchecked Sendable {
        private let lock = NSLock()
        private let reply: @Sendable (URLRequest) -> Reply
        private var recorded: [URLRequest] = []
        private var started: [CheckedContinuation<Void, Never>] = []
        private var stopped: [CheckedContinuation<Void, Never>] = []
        private var didStop = false

        init(reply: @escaping @Sendable (URLRequest) -> Reply) { self.reply = reply }

        var requests: [URLRequest] { lock.withLock { recorded } }

        func receive(_ request: URLRequest) -> Reply {
            let waiters = lock.withLock {
                recorded.append(request)
                let waiters = started
                started.removeAll()
                return waiters
            }

            for waiter in waiters { waiter.resume() }
            return reply(request)
        }

        func stop() {
            let waiters = lock.withLock {
                didStop = true
                let waiters = stopped
                stopped.removeAll()
                return waiters
            }

            for waiter in waiters { waiter.resume() }
        }

        func waitUntilStarted() async {
            await withCheckedContinuation { continuation in
                let ready = lock.withLock {
                    if !recorded.isEmpty { return true }
                    started.append(continuation)
                    return false
                }

                if ready { continuation.resume() }
            }
        }

        func waitUntilStopped() async {
            await withCheckedContinuation { continuation in
                let ready = lock.withLock {
                    if didStop { return true }
                    stopped.append(continuation)
                    return false
                }

                if ready { continuation.resume() }
            }
        }
    }
}

private final class StubGitHubURLProtocol: URLProtocol, @unchecked Sendable {
    static let registry = Registry()

    final class Registry: @unchecked Sendable {
        private let lock = NSLock()
        private var states: [String: StubGitHubNetwork.State] = [:]
        func insert(_ state: StubGitHubNetwork.State, host: String) {
            lock.withLock { states[host] = state }
        }

        func remove(host: String) { lock.withLock { states[host] = nil } }
        func state(host: String) -> StubGitHubNetwork.State? { lock.withLock { states[host] } }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let host = url.host,
            let state = Self.registry.state(host: host)
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }

        switch state.receive(request) {
        case .http(let status, let headers, let data):
            let response = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        case .error(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        case .suspended:
            break
        }
    }

    override func stopLoading() {
        guard let host = request.url?.host else { return }

        Self.registry.state(host: host)?.stop()
    }
}

enum GitHubJSON {
    static var repository: [String: Any] {
        [
            "id": 123, "name": "swift-example", "full_name": "example/swift-example",
            "owner": ["login": "example"], "description": NSNull(), "language": NSNull(),
            "stargazers_count": 42, "forks_count": 3,
            "html_url": "https://github.com/example/swift-example",
        ]
    }

    static func response(
        items: [[String: Any]] = [repository], incomplete: Bool = false, total: Int = 1
    ) throws -> Data {
        try JSONSerialization.data(withJSONObject: [
            "total_count": total, "incomplete_results": incomplete, "items": items,
            "future_field": "ignored",
        ])
    }
}
