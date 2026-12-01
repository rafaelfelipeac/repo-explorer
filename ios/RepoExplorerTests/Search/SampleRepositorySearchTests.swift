import Testing

@testable import RepoExplorer

struct SampleRepositorySearchTests {
    @Test
    func matchesKeywordsWithoutCaseSensitivity() async throws {
        let results = try await SampleRepositorySearch(delay: .zero).search(query: " SWIFT ")
        #expect(results.map(\.name) == ["swift-notes", "swiftui-catalog"])
    }

    @Test
    func supportsOwnerAndLanguageMatches() async throws {
        let repository = SampleRepositorySearch(delay: .zero)
        let byLanguage = try await repository.search(query: "Kotlin")
        #expect(byLanguage.map(\.name) == ["compose-patterns"])
        let byOwner = try await repository.search(query: "sample-dev")
        #expect(byOwner.map(\.name) == ["swift-notes", "swiftui-catalog", "compose-patterns"])
        let byDescription = try await repository.search(query: "Android developers")
        #expect(byDescription.map(\.name) == ["swift-notes"])
        let minimal = try await repository.search(query: "minimal")
        #expect(minimal.map(\.name) == ["minimal-repository"])
        #expect(minimal.first?.description == nil)
        #expect(minimal.first?.language == nil)
        #expect(minimal.first?.stars == 0)
    }

    @Test(arguments: ["", "   ", "no-matching-repositories"])
    func returnsNoResultsForBlankOrUnmatchedKeywords(query: String) async throws {
        let results = try await SampleRepositorySearch(delay: .zero).search(query: query)
        #expect(results.isEmpty)
    }
}
