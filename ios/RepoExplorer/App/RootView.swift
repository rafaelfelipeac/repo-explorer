import SwiftUI

@MainActor
struct RootView: View {
    @State private var viewModel: SearchViewModel
    @State private var path: [AppRoute] = []
    private let detailsRepository: any RepositoryDetailsLoading

    init(searchRepository: any RepositorySearch, detailsRepository: any RepositoryDetailsLoading) {
        _viewModel = State(initialValue: SearchViewModel(repository: searchRepository))
        self.detailsRepository = detailsRepository
    }

    var body: some View {
        NavigationStack(path: $path) {
            SearchScreen(
                state: viewModel.state,
                query: Binding(get: { viewModel.state.query }, set: viewModel.editQuery),
                onSubmit: { viewModel.submit() }, onRetry: { viewModel.retry() },
                onSelectRepository: { path.append(.repositoryDetails(id: $0)) },
                onSort: { viewModel.changeSort($0) },
                onLanguage: { viewModel.changeLanguage($0) },
                onLoadPage: { viewModel.loadNextPage($0) }
            )
            .navigationTitle("Search")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .repositoryDetails(let id):
                    DetailsDestination(repositoryID: id, repository: detailsRepository)
                }
            }
        }

        // Covering Search with Details does not remove its feature owner.
        .onDisappear { viewModel.cancelSearch() }
    }
}

#Preview {
    RootView(
        searchRepository: SampleRepositorySearch(), detailsRepository: SampleRepositoryDetails())
}
