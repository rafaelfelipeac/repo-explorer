import Foundation

struct SearchRequest: Equatable, Sendable {
    let keyword: String
    let options: SearchOptions

    init(keyword: String, options: SearchOptions = SearchOptions()) {
        self.keyword = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        self.options = options
    }
}

struct SearchOptions: Equatable, Sendable {
    var sort: SearchSort = .bestMatch
    var language: SearchLanguage?
}

enum SearchSort: CaseIterable, Hashable, Sendable {
    case bestMatch, stars, updated
}

struct SearchLanguage: Equatable, Sendable {
    let name: String

    init?(_ input: String) {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !name.isEmpty, !name.contains("\""), !name.contains("\\"),
            !name.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        else { return nil }

        self.name = name
    }
}
