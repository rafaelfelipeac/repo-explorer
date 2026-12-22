import SwiftUI

@main
@MainActor
struct RepoExplorerApp: App {
    private let dependencies = AppComposition.makeDependencies()

    var body: some Scene {
        WindowGroup {
            if let action = dependencies.openURLOverride {
                root.environment(\.openURL, action)
            } else {
                root
            }
        }
    }

    private var root: some View {
        RootView(
            searchRepository: dependencies.search, detailsRepository: dependencies.details,
            favoritesRepository: dependencies.favorites, settingsRepository: dependencies.settings)
    }
}
