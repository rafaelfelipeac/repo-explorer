protocol SettingsRepository: Sendable {
    func loadTheme() async throws -> AppTheme
    func saveTheme(_ theme: AppTheme) async throws
}
