import Foundation

actor FileSettingsRepository: SettingsRepository {
    private let fileURL: URL

    init(fileURL: URL = URL.applicationSupportDirectory.appending(path: "Appearance.json")) {
        self.fileURL = fileURL
    }

    func loadTheme() throws -> AppTheme {
        do {
            let data = try Data(contentsOf: fileURL)

            return try JSONDecoder().decode(AppTheme.self, from: data)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return .system
        }
    }

    func saveTheme(_ theme: AppTheme) throws {
        let data = try JSONEncoder().encode(theme)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        try data.write(to: fileURL, options: .atomic)
    }
}
