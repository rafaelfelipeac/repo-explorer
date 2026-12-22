import Foundation
import Testing

@testable import RepoExplorer

struct FileSettingsRepositoryTests {
    @Test func missingFileDefaultsToSystemAndChoicesSurviveReopen() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }

        let file = directory.appending(path: "Appearance.json")
        let repository = FileSettingsRepository(fileURL: file)

        #expect(try await repository.loadTheme() == .system)

        for theme in [AppTheme.dark, .light, .system] {
            try await repository.saveTheme(theme)

            let reopened = FileSettingsRepository(fileURL: file)
            #expect(try await reopened.loadTheme() == theme)
        }
    }

    @Test func unreadableDataAndFailedWritesSurfaceErrors() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }

        let file = directory.appending(path: "Appearance.json")
        let repository = FileSettingsRepository(fileURL: file)
        try Data("invalid".utf8).write(to: file)

        await #expect(throws: DecodingError.self) {
            try await repository.loadTheme()
        }

        let invalidTarget = FileSettingsRepository(fileURL: directory)
        await #expect(throws: (any Error).self) {
            try await invalidTarget.saveTheme(.dark)
        }
        #expect(try Data(contentsOf: file) == Data("invalid".utf8))
    }
}
