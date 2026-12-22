import Foundation
import Testing

@testable import RepoExplorer

@MainActor
struct SettingsViewModelTests {
    @Test func failedReadBlocksWritesUntilRetrySucceeds() async {
        let repository = StubSettingsRepository(initial: .dark, failRead: true)
        let model = SettingsViewModel(repository: repository)

        await model.load()
        #expect(model.state == .readFailed)
        await model.select(.light)
        #expect(await repository.attemptedThemes.isEmpty)

        await model.load()
        #expect(model.state == .ready(.dark))
    }

    @Test func failedSaveKeepsConfirmedThemeAndRetryPersistsChoice() async {
        let repository = StubSettingsRepository(initial: .dark, failWrite: true)
        let model = SettingsViewModel(repository: repository)
        await model.load()

        await model.select(.light)
        #expect(model.state == .saveFailed(confirmed: .dark, requested: .light))
        #expect(model.state.theme == .dark)
        #expect(await repository.theme == .dark)

        await model.retrySave()
        #expect(model.state == .ready(.light))
        #expect(await repository.theme == .light)

        await model.select(.light)
        #expect(await repository.attemptedThemes == [.light, .light])
    }

    @Test func pendingSaveBlocksOtherSelectionsAndRetainsConfirmedTheme() async {
        let started = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let release = AsyncStream<Void>.makeStream()
        let repository = StubSettingsRepository {
            started.continuation.yield(())
            for await _ in release.stream { break }
        }
        let model = SettingsViewModel(repository: repository)
        await model.load()

        let save = Task { await model.select(.dark) }
        for await _ in started.stream { break }

        #expect(model.state == .saving(.system))
        #expect(!model.state.canSelect)
        await model.select(.light)
        #expect(await repository.attemptedThemes == [.dark])

        release.continuation.finish()
        await save.value
        #expect(model.state == .ready(.dark))
    }
}

private actor StubSettingsRepository: SettingsRepository {
    private(set) var theme: AppTheme
    private(set) var attemptedThemes: [AppTheme] = []
    private var failRead: Bool
    private var failWrite: Bool
    private let beforeSave: @Sendable () async -> Void

    init(
        initial: AppTheme = .system, failRead: Bool = false, failWrite: Bool = false,
        beforeSave: @escaping @Sendable () async -> Void = {}
    ) {
        theme = initial
        self.failRead = failRead
        self.failWrite = failWrite
        self.beforeSave = beforeSave
    }

    func loadTheme() throws -> AppTheme {
        if failRead {
            failRead = false
            throw CocoaError(.fileReadNoPermission)
        }

        return theme
    }

    func saveTheme(_ theme: AppTheme) async throws {
        attemptedThemes.append(theme)
        if failWrite {
            failWrite = false
            throw CocoaError(.fileWriteNoPermission)
        }

        await beforeSave()
        self.theme = theme
    }
}
