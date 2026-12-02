import Foundation
import Testing

@testable import RepoExplorer

struct GitHubRepositoryURLTests {
    @Test(arguments: [
        "https://github.com/example/swift-example", "https://GITHUB.COM:443/example/swift-example",
    ])
    func acceptsAndNormalizesCanonicalLinks(candidate: String) {
        #expect(
            GitHubRepositoryURL.validated(candidate, owner: "example", name: "swift-example")?
                .absoluteString == "https://github.com/example/swift-example")
    }

    @Test(arguments: [
        "http://github.com/example/swift-example", "javascript:alert(1)",
        "https://github.com.evil.test/example/swift-example",
        "https://evil.test/example/swift-example",
        "https://user@github.com/example/swift-example",
        "https://github.com:444/example/swift-example",
        "https://github.com/example/other", "https://github.com/example/swift-example/issues",
        "https://github.com/example/swift-example?query=1",
        "https://github.com/example/swift-example#readme",
        "https://github.com/example%2Fswift-example", "https://github.com/example/swift-example/",
        "not a URL",
    ])
    func rejectsNoncanonicalLinks(candidate: String) {
        #expect(
            GitHubRepositoryURL.validated(candidate, owner: "example", name: "swift-example") == nil
        )
    }
}
