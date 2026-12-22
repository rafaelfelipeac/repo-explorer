import SwiftUI

struct SettingsScreen: View {
    let state: SettingsUiState
    let onSelect: @MainActor @Sendable (AppTheme) async -> Void
    let onRetryLoad: @MainActor @Sendable () async -> Void
    let onRetrySave: @MainActor @Sendable () async -> Void

    var body: some View {
        Form {
            Section("Appearance") {
                switch state {
                case .idle, .loading:
                    ProgressView("Loading appearance…")
                        .accessibilityIdentifier("settings.loading")

                case .readFailed:
                    Text("Couldn’t load appearance.")
                        .accessibilityIdentifier("settings.readError")
                    Button("Retry") { Task { await onRetryLoad() } }
                        .accessibilityIdentifier("settings.retryRead")

                case .ready, .saving, .saveFailed:
                    choices
                }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var choices: some View {
        ForEach(AppTheme.allCases, id: \.self) { theme in
            Button {
                Task { await onSelect(theme) }
            } label: {
                HStack {
                    Text(theme.title)
                    Spacer()
                    if theme == state.theme {
                        Image(systemName: "checkmark")
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                    }
                }
                .foregroundStyle(.primary)
                .contentShape(Rectangle())
            }
            .accessibilityAddTraits(theme == state.theme ? .isSelected : [])
            .accessibilityIdentifier("settings.theme.\(theme.rawValue)")
            .disabled(!state.canSelect)
        }

        if case .saving = state {
            ProgressView("Saving appearance…")
                .accessibilityIdentifier("settings.saving")
        }

        if case .saveFailed = state {
            Text("Couldn’t save appearance.")
                .accessibilityIdentifier("settings.saveError")
            Button("Retry") { Task { await onRetrySave() } }
                .accessibilityIdentifier("settings.retrySave")
        }
    }
}

extension AppTheme {
    fileprivate var title: LocalizedStringKey {
        switch self {
        case .system: "System default"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
