import Testing

@testable import RepoExplorer

struct SearchRequestTests {
    @Test(arguments: ["Swift", "C++", "C#", "Common Lisp", "  Objective-C  "])
    func validLanguageNamesAreTrimmed(input: String) throws {
        let language = try #require(SearchLanguage(input))
        #expect(!language.name.isEmpty)
        #expect(language.name == input.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    @Test(arguments: [
        "", "  ", "Swift\" OR stars:>0", "Swift\\", "Sw\nift", "Sw\tift", "Sw\u{007F}ift",
    ])
    func rejectsInvalidLanguageNames(input: String) {
        #expect(SearchLanguage(input) == nil)
    }

    @Test
    func requestSnapshotsItsOptions() {
        var options = SearchOptions()
        let request = SearchRequest(keyword: " swift\n", options: options)
        options.sort = .stars

        #expect(request.keyword == "swift")
        #expect(request.options.sort == .bestMatch)
    }
}
