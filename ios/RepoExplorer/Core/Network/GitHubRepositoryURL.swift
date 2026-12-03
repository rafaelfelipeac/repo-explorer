import Foundation

enum GitHubRepositoryURL {
    static func validated(_ candidate: String, owner: String, name: String) -> URL? {
        let allowed = CharacterSet(
            charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-")

        guard
            [owner, name].allSatisfy({ segment in
                !segment.isEmpty && segment != "." && segment != ".."
                    && segment.unicodeScalars.allSatisfy(allowed.contains)
            }), let parts = URLComponents(string: candidate),
            parts.scheme?.lowercased() == "https", parts.host?.lowercased() == "github.com",
            parts.user == nil, parts.password == nil, parts.port == nil || parts.port == 443,
            parts.query == nil, parts.fragment == nil,
            parts.percentEncodedPath.caseInsensitiveCompare("/\(owner)/\(name)") == .orderedSame
        else { return nil }

        return URL(string: "https://github.com" + parts.percentEncodedPath)
    }
}
