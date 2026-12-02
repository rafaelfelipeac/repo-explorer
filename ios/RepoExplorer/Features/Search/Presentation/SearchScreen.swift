import SwiftUI

@MainActor
struct SearchScreen: View {
    let state: SearchUiState
    @Binding var query: String
    let onSubmit: @MainActor @Sendable () -> Void
    let onRetry: @MainActor @Sendable () -> Void
    let onSelectRepository: @MainActor @Sendable (Int64) -> Void

    @FocusState private var queryFocused: Bool
    var body: some View {
        RetryCooldown(retryAt: state.retryAllowedAt) { cooldownActive in
            content(cooldownActive: cooldownActive)
        }
    }

    private func content(cooldownActive: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Search")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("search.title")
                .padding(.horizontal, AppLayout.screenPadding)
                .padding(.vertical, AppLayout.medium)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: AppLayout.large) {
                        controls(cooldownActive: cooldownActive).id("search.controls")
                        searchContent(cooldownActive: cooldownActive)
                    }
                    .padding(AppLayout.screenPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollDismissesKeyboard(.interactively)
                .accessibilityIdentifier("search.scroll")
                .onChange(of: state.status) { _, status in
                    if case .loading = status {
                        proxy.scrollTo("search.controls", anchor: .top)
                    }
                }
            }
        }
    }

    private func controls(cooldownActive: Bool) -> some View {
        VStack(alignment: .leading, spacing: AppLayout.medium) {
            VStack(alignment: .leading, spacing: AppLayout.extraSmall) {
                Text("Repository keyword")
                    .font(.subheadline)
                TextField("", text: $query)
                    .textFieldStyle(.plain)
                    .padding(AppLayout.medium)
                    .overlay {
                        RoundedRectangle(cornerRadius: AppLayout.small)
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
                .disabled(state.isSubmittingDraft || cooldownActive)
                .accessibilityIdentifier("search.submit")
        }
    }

    @ViewBuilder
    private func searchContent(cooldownActive: Bool) -> some View {
        switch state.status {
        case .idle:
            statusText("Search public repositories on GitHub.", identifier: "search.idle")
        case .loading(let query):
            HStack(spacing: AppLayout.medium) {
                ProgressView()
                    .frame(width: AppLayout.progressSize, height: AppLayout.progressSize)
                statusText("Searching for “\(query)”…", identifier: "search.loading")
            }
        case .results(let query, let repositories, let incomplete):
            statusText("Results for “\(query)”", identifier: "search.results")
            if incomplete { incompleteNotice }
            ForEach(repositories) { repository in
                Button {
                    queryFocused = false
                    onSelectRepository(repository.id)
                } label: {
                    RepositoryRow(repository: repository)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("repository.\(repository.id)")
            }
        case .empty(let query, let incomplete):
            if incomplete {
                statusText("No repositories returned for “\(query)”.", identifier: "search.empty")
                incompleteNotice
            } else {
                statusText("No repositories found for “\(query)”.", identifier: "search.empty")
            }
        case .failure(let query, let failure):
            VStack(alignment: .leading, spacing: AppLayout.small) {
                statusText("Couldn’t search for “\(query)”", identifier: "search.error")
                RepositoryFailureMessage(failure: failure)
                Button("Retry") {
                    queryFocused = false
                    onRetry()
                }
                .buttonStyle(.borderedProminent)
                .disabled(cooldownActive)
                .accessibilityIdentifier("search.retry")
            }
        }
    }

    private var incompleteNotice: some View {
        Text("GitHub returned incomplete results. Some matches may be missing.")
            .font(.subheadline)
            .accessibilityIdentifier("search.incomplete")
    }

    private func statusText(_ key: LocalizedStringKey, identifier: String) -> some View {
        Text(key)
            .font(.headline)
            .accessibilityIdentifier(identifier)
    }

    private func submit() {
        guard state.retryAllowedAt.map({ $0 > Date() }) != true else { return }
        if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            queryFocused = false
        }
        onSubmit()
    }
}

#Preview("Initial") {
    SearchScreen(
        state: SearchUiState(), query: .constant(""), onSubmit: {}, onRetry: {},
        onSelectRepository: { _ in })
}

#Preview("Results") {
    SearchScreen(
        state: SearchUiState(
            query: "swift",
            status: .results(query: "swift", repositories: SampleRepositorySearch.repositories)
        ),
        query: .constant("swift"), onSubmit: {}, onRetry: {}, onSelectRepository: { _ in }
    )
}

#Preview("Failure") {
    SearchScreen(
        state: SearchUiState(
            query: "swift", status: .failure(query: "swift", failure: .connectivity)),
        query: .constant("swift"), onSubmit: {}, onRetry: {}, onSelectRepository: { _ in }
    )
}
