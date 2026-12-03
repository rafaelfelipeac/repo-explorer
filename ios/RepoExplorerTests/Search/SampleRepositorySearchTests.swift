import Testing

@testable import RepoExplorer

struct SampleRepositorySearchTests {
    @Test
    func matchesKeywordsWithoutCaseSensitivity() async throws {
        let results = try await SampleRepositorySearch(delay: .zero).search(query: " SWIFT ")

        #expect(results.repositories.map(\.name) == ["swift-notes", "swiftui-catalog"])
    }

    @Test
    func supportsOwnerAndLanguageMatches() async throws {
        let repository = SampleRepositorySearch(delay: .zero)

        let byLanguage = try await repository.search(query: "Kotlin")

        #expect(byLanguage.repositories.map(\.name) == ["compose-patterns"])

        let byOwner = try await repository.search(query: "sample-dev")

        #expect(
            byOwner.repositories.map(\.name) == [
                "swift-notes", "swiftui-catalog", "compose-patterns",
            ])

        let byDescription = try await repository.search(query: "Android developers")

        #expect(byDescription.repositories.map(\.name) == ["swift-notes"])

        let minimal = try await repository.search(query: "minimal")

        #expect(minimal.repositories.map(\.name) == ["minimal-repository"])
        #expect(minimal.repositories.first?.description == nil)
        #expect(minimal.repositories.first?.language == nil)
        #expect(minimal.repositories.first?.stars == 0)
    }

    @Test(arguments: ["", "   ", "no-matching-repositories"])
    func returnsNoResultsForBlankOrUnmatchedKeywords(query: String) async throws {
        let results = try await SampleRepositorySearch(delay: .zero).search(query: query)

        #expect(results.repositories.isEmpty)
    }
}
