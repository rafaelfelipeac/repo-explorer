enum SettingsUiState: Equatable {
    case idle
    case loading
    case readFailed
    case ready(AppTheme)
    case saving(AppTheme)
    case saveFailed(confirmed: AppTheme, requested: AppTheme)

    var theme: AppTheme {
        switch self {
        case .idle, .loading, .readFailed: .system
        case .ready(let theme), .saving(let theme), .saveFailed(let theme, _): theme
        }
    }

    var canSelect: Bool {
        switch self {
        case .ready, .saveFailed: true
        default: false
        }
    }
}
