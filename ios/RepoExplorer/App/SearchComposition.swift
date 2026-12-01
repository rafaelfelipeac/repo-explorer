import Foundation

enum SearchComposition {
    static func makeRepository() -> any RepositorySearch {
        #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--ui-test-search-retry") {
                return RetrySampleRepositorySearch()
            }
        #endif
        return SampleRepositorySearch()
    }
}

#if DEBUG
    // UI automation exercises recovery through dependency injection, without magic queries
    // or scenario controls in the product interface. Release always uses the sample catalog.
    private actor RetrySampleRepositorySearch: RepositorySearch {
        private var attempts = 0

        func search(query: String) async throws -> [RepositorySummary] {
            attempts += 1
            if attempts == 1 { throw SearchFailure.unavailable }
            return try await SampleRepositorySearch(delay: .zero).search(query: query)
        }
    }
#endif
