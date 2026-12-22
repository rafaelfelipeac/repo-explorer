import Foundation

enum SettingsComposition {
    static func makeRepository() -> any SettingsRepository {
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments

            if arguments.contains(where: { $0.hasPrefix("--ui-test-") }) {
                let prefix = "--ui-test-settings-store="
                if let argument = arguments.first(where: { $0.hasPrefix(prefix) }),
                    let storeID = UUID(uuidString: String(argument.dropFirst(prefix.count)))
                {
                    let file = URL.applicationSupportDirectory
                        .appending(path: "UITestSettings", directoryHint: .isDirectory)
                        .appending(path: "\(storeID.uuidString).json")

                    return FileSettingsRepository(fileURL: file)
                }

                return SampleSettingsRepository(
                    failRead: arguments.contains("--ui-test-settings=readFailure"),
                    failWrite: arguments.contains("--ui-test-settings=writeFailure"))
            }
        #endif

        return FileSettingsRepository()
    }
}

#if DEBUG
    actor SampleSettingsRepository: SettingsRepository {
        private var theme = AppTheme.system
        private var failRead: Bool
        private var failWrite: Bool

        init(failRead: Bool = false, failWrite: Bool = false) {
            self.failRead = failRead
            self.failWrite = failWrite
        }

        func loadTheme() throws -> AppTheme {
            if failRead {
                failRead = false
                throw CocoaError(.fileReadNoPermission)
            }

            return theme
        }

        func saveTheme(_ theme: AppTheme) throws {
            if failWrite {
                failWrite = false
                throw CocoaError(.fileWriteNoPermission)
            }

            self.theme = theme
        }
    }
#endif
