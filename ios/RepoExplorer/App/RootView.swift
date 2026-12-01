import SwiftUI

@MainActor
struct RootView: View {
    @State private var viewModel: SearchViewModel

    init(repository: any RepositorySearch) {
        _viewModel = State(initialValue: SearchViewModel(repository: repository))
    }

    var body: some View {
        SearchScreen(
            state: viewModel.state,
            onEditQuery: viewModel.editQuery,
            onSubmit: { viewModel.submit() },
            onRetry: { viewModel.retry() }
        )
        .onDisappear { viewModel.cancelSearch() }
    }
}

#Preview {
    RootView(repository: SampleRepositorySearch())
}
