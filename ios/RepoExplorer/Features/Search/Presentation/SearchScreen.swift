import SwiftUI

@MainActor
struct SearchScreen: View {
    let state: SearchUiState
    let onEditQuery: @MainActor @Sendable (String) -> Void
    let onSubmit: @MainActor @Sendable () -> Void
    let onRetry: @MainActor @Sendable () -> Void

    @FocusState private var queryFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Search")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("search.title")
                .padding(.horizontal, SearchLayout.screenPadding)
                .padding(.vertical, SearchLayout.medium)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: SearchLayout.large) {
                        controls.id("search.controls")
                        searchContent
                    }
                    .padding(SearchLayout.screenPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: state.status) { _, status in
                    if case .loading = status {
                        proxy.scrollTo("search.controls", anchor: .top)
                    }
                }
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: SearchLayout.medium) {
            Text("Sample repositories")
                .font(.caption)
                .accessibilityIdentifier("search.sampleData")

            VStack(alignment: .leading, spacing: SearchLayout.extraSmall) {
                Text("Repository keyword")
                    .font(.subheadline)
                TextField(
                    "",
                    text: Binding(get: { state.query }, set: onEditQuery)
                )
                .textFieldStyle(.plain)
                .padding(SearchLayout.medium)
                .overlay {
                    RoundedRectangle(cornerRadius: SearchLayout.small)
                        .strokeBorder(state.queryRequired ? Color.red : Color.secondary)
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($queryFocused)
                .onSubmit(submit)
                .accessibilityLabel(Text("Repository keyword"))
                .accessibilityIdentifier("search.query")

                if state.queryRequired {
                    Text("Enter a search term.")
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("search.validation")
                }
            }

            Button("Search", action: submit)
                .buttonStyle(.borderedProminent)
                .disabled(state.isSubmittingDraft)
                .accessibilityIdentifier("search.submit")
        }
    }

    @ViewBuilder
    private var searchContent: some View {
        switch state.status {
        case .idle:
            statusText("Search public repositories on GitHub.", identifier: "search.idle")
        case .loading(let query):
            HStack(spacing: SearchLayout.medium) {
                ProgressView()
                    .frame(width: SearchLayout.progressSize, height: SearchLayout.progressSize)
                statusText("Searching for “\(query)”…", identifier: "search.loading")
            }
        case .results(let query, let repositories):
            statusText("Results for “\(query)”", identifier: "search.results")
            ForEach(repositories) { repository in
                RepositoryRow(repository: repository)
            }
        case .empty(let query):
            statusText("No repositories found for “\(query)”.", identifier: "search.empty")
        case .failure(let query, let failure):
            VStack(alignment: .leading, spacing: SearchLayout.small) {
                statusText("Couldn’t search for “\(query)”", identifier: "search.error")
                switch failure {
                case .unavailable:
                    Text("Search is temporarily unavailable. Try again.")
                case .unexpected:
                    Text("The search couldn’t be completed. Try again.")
                }
                Button("Retry") {
                    queryFocused = false
                    onRetry()
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("search.retry")
            }
        }
    }

    private func statusText(_ key: LocalizedStringKey, identifier: String) -> some View {
        Text(key)
            .font(.headline)
            .accessibilityIdentifier(identifier)
    }

    private func submit() {
        if !state.trimmedQuery.isEmpty {
            queryFocused = false
        }
        onSubmit()
    }
}

#Preview("Initial") {
    SearchScreen(state: SearchUiState(), onEditQuery: { _ in }, onSubmit: {}, onRetry: {})
}

#Preview("Results") {
    SearchScreen(
        state: SearchUiState(
            query: "swift",
            status: .results(query: "swift", repositories: SampleRepositorySearch.repositories)
        ),
        onEditQuery: { _ in }, onSubmit: {}, onRetry: {}
    )
}

#Preview("Failure") {
    SearchScreen(
        state: SearchUiState(
            query: "swift", status: .failure(query: "swift", failure: .unavailable)),
        onEditQuery: { _ in }, onSubmit: {}, onRetry: {}
    )
}
