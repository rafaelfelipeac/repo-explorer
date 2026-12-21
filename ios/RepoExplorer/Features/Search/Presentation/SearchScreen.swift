import SwiftUI

@MainActor
struct SearchScreen: View {
    let state: SearchUiState
    @Binding var query: String
    let onSubmit: @MainActor @Sendable () -> Void
    let onRetry: @MainActor @Sendable () -> Void
    let onSelectRepository: @MainActor @Sendable (Int64) -> Void

    let onSort: @MainActor @Sendable (SearchSort) -> Void
    let onLanguage: @MainActor @Sendable (SearchLanguage?) -> Void
    let onLoadPage: @MainActor @Sendable (SearchPageRequest) -> Void

    var favorites = FavoritesUiState()
    var onSetFavorite: @MainActor @Sendable (RepositorySummary, Bool) -> Void = { _, _ in }
    var onRetryFavorites: @MainActor @Sendable () -> Void = {}

    @FocusState private var queryFocused: Bool
    @State private var visible = false

    var body: some View {
        RetryCooldown(retryAt: state.retryAllowedAt) { cooldownActive in
            content(cooldownActive: cooldownActive)
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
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
                .onChange(of: state.generation) { _, _ in
                    proxy.scrollTo("search.controls", anchor: .top)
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

            SearchOptionsControls(
                options: state.options,
                onSort: {
                    queryFocused = false
                    onSort($0)
                },
                onLanguage: {
                    queryFocused = false
                    onLanguage($0)
                })
        }
    }

    @ViewBuilder
    private func searchContent(cooldownActive: Bool) -> some View {
        switch state.status {
        case .idle:
            statusText("Search public repositories on GitHub.", identifier: "search.idle")

        case .loading(let request):
            HStack(spacing: AppLayout.medium) {
                ProgressView()
                    .frame(width: AppLayout.progressSize, height: AppLayout.progressSize)
                statusText("Searching for “\(request.keyword)”…", identifier: "search.loading")
            }

        case .results(let results):
            statusText("Results for “\(results.request.keyword)”", identifier: "search.results")

            if results.incomplete { incompleteNotice }

            ForEach(Array(results.repositories.enumerated()), id: \.element.id) {
                index, repository in
                SearchRepositoryButton(
                    repository: repository, favorite: favorites.favorite(for: repository.id),
                    onSetFavorite: onSetFavorite, onRetryFavorites: onRetryFavorites,
                    pageRequest: state.nextPageRequest,
                    shouldPrefetch: index >= max(0, results.repositories.count - 4),
                    searchVisible: visible,
                    onSelect: { id in
                        queryFocused = false
                        onSelectRepository(id)
                    }, onLoadPage: onLoadPage)
            }

            paginationContent(results.pagination, cooldownActive: cooldownActive)

        case .empty(let request, let incomplete):
            if incomplete {
                statusText(
                    "No repositories returned for “\(request.keyword)”.", identifier: "search.empty"
                )
                incompleteNotice
            } else {
                statusText(
                    "No repositories found for “\(request.keyword)”.", identifier: "search.empty")
            }

        case .failure(let request, let failure):
            VStack(alignment: .leading, spacing: AppLayout.small) {
                statusText("Couldn’t search for “\(request.keyword)”", identifier: "search.error")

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

    @ViewBuilder
    private func paginationContent(_ pagination: SearchPagination, cooldownActive: Bool)
        -> some View
    {
        switch pagination {
        case .available, .end: EmptyView()

        case .loading:
            HStack(spacing: AppLayout.medium) {
                ProgressView()
                Text("Loading more repositories…")
                    .accessibilityIdentifier("search.page.loading")
            }

        case .failure(_, let failure):
            VStack(alignment: .leading, spacing: AppLayout.small) {
                Text("Couldn’t load more repositories")
                    .font(.headline)
                    .accessibilityIdentifier("search.page.error")

                RepositoryFailureMessage(failure: failure)

                Button("Retry", action: onRetry)
                    .buttonStyle(.borderedProminent)
                    .disabled(cooldownActive)
                    .accessibilityIdentifier("search.page.retry")
            }

        case .limitReached:
            Text(
                "GitHub only provides the first 1,000 search results. Narrow your search to find more."
            )
            .accessibilityIdentifier("search.page.limit")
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
        onSelectRepository: { _ in }, onSort: { _ in }, onLanguage: { _ in }, onLoadPage: { _ in })
}

#Preview("Results") {
    SearchScreen(
        state: SearchUiState(
            query: "swift",
            status: .results(
                SearchResults(
                    request: SearchRequest(keyword: "swift"),
                    repositories: SampleRepositorySearch.repositories))),
        query: .constant("swift"), onSubmit: {}, onRetry: {}, onSelectRepository: { _ in },
        onSort: { _ in }, onLanguage: { _ in }, onLoadPage: { _ in })
}
