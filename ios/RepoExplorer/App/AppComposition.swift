import SwiftUI

struct AppDependencies {
    let search: any RepositorySearch
    let details: any RepositoryDetailsLoading
    let favorites: any FavoritesRepository
    let settings: any SettingsRepository
    let openURLOverride: OpenURLAction?
}

@MainActor
enum AppComposition {
    static func makeDependencies() -> AppDependencies {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        configuration.urlCache = nil

        let client = GitHubClient(session: URLSession(configuration: configuration))
        let details = DetailsComposition.makeRepository(client: client)
        let favorites = FavoritesComposition.makeRepository()
        let settings = SettingsComposition.makeRepository()

        #if DEBUG
            if DetailsScenario.current == .many {
                return AppDependencies(
                    search: ManySampleSearch(), details: details, favorites: favorites,
                    settings: settings,
                    openURLOverride: nil)
            }

            if DetailsScenario.current == .openURLFailure {
                return AppDependencies(
                    search: SearchComposition.makeRepository(client: client),
                    details: details, favorites: favorites, settings: settings,
                    openURLOverride: OpenURLAction { _ in .discarded })
            }
        #endif

        return AppDependencies(
            search: SearchComposition.makeRepository(client: client),
            details: details, favorites: favorites, settings: settings, openURLOverride: nil)
    }
}
