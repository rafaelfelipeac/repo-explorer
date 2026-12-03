import Foundation

enum GitHubPagination {
    static let pageSize = 30
    static let resultLimit = 1_000
    static let lastPage = 34

    static func hasNextLink(_ header: String?) -> Bool {
        guard let header else { return false }

        return split(header, separator: ",").contains { entry in
            let parts = split(entry, separator: ";").map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            }

            guard let target = parts.first, target.hasPrefix("<"), target.hasSuffix(">"),
                target.count > 2
            else { return false }

            return parts.dropFirst().contains { parameter in
                let pair = parameter.split(separator: "=", maxSplits: 1).map {
                    $0.trimmingCharacters(in: .whitespacesAndNewlines)
                }

                guard pair.count == 2, pair[0].lowercased() == "rel" else { return false }

                var value = pair[1]

                if value.hasPrefix("\"") {
                    guard value.hasSuffix("\""), value.count >= 2 else { return false }

                    value = String(value.dropFirst().dropLast())
                } else if value.contains("\"") {
                    return false
                }

                return value.split(whereSeparator: \.isWhitespace).contains {
                    $0.lowercased() == "next"
                }
            }
        }
    }

    // Commas in URLs and separators in quoted parameters are not delimiters.
    private static func split(_ value: String, separator: Character) -> [String] {
        var parts: [String] = []
        var current = ""
        var quoted = false
        var angle = false
        var escaped = false

        for character in value {
            if escaped {
                escaped = false
            } else if quoted && character == "\\" {
                escaped = true
            } else if character == "\"" {
                quoted.toggle()
            } else if !quoted && character == "<" {
                angle = true
            } else if !quoted && character == ">" {
                angle = false
            }

            if character == separator && !quoted && !angle {
                parts.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }

        parts.append(current)

        return parts
    }
}
