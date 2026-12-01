import SwiftUI

@main
@MainActor
struct RepoExplorerApp: App {
    private let searchRepository = SearchComposition.makeRepository()

    var body: some Scene {
        WindowGroup {
            RootView(repository: searchRepository)
        }
    }
}
