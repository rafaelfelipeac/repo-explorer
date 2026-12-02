import SwiftUI

@MainActor
struct DetailsDestination: View {
    @State private var viewModel: DetailsViewModel

    init(repositoryID: Int64, repository: any RepositoryDetailsLoading) {
        _viewModel = State(
            initialValue: DetailsViewModel(repositoryID: repositoryID, repository: repository))
    }

    var body: some View {
        DetailsScreen(state: viewModel.state, onRetry: { viewModel.retry() })
            .navigationTitle("Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .task { viewModel.load() }
            // load() starts a ViewModel-owned task, so cancellation is explicit.
            .onDisappear { viewModel.cancelLoading() }
    }
}
