import Observation

@MainActor
@Observable
final class SettingsViewModel {
    private(set) var state = SettingsUiState.idle
    private let repository: any SettingsRepository

    init(repository: any SettingsRepository) {
        self.repository = repository
    }

    func load() async {
        guard state == .idle || state == .readFailed else { return }

        state = .loading

        do {
            let theme = try await repository.loadTheme()

            state = .ready(theme)
        } catch {
            state = .readFailed
        }
    }

    func select(_ theme: AppTheme) async {
        guard state.canSelect, theme != state.theme else { return }

        let confirmed = state.theme
        state = .saving(confirmed)

        do {
            try await repository.saveTheme(theme)

            state = .ready(theme)
        } catch {
            state = .saveFailed(confirmed: confirmed, requested: theme)
        }
    }

    func retrySave() async {
        guard case .saveFailed(_, let requested) = state else { return }

        await select(requested)
    }
}
