import SwiftUI

@MainActor
struct SearchScreen: View {
    let state: SearchUiState
    @Binding var query: String
    let onSubmit: @MainActor @Sendable () -> Void
    let onRetry: @MainActor @Sendable () -> Void

    @FocusState private var queryFocused: Bool
    @State private var currentDate = Date()

    var body: some View {
        content(cooldownActive: state.retryAllowedAt.map { $0 > currentDate } ?? false)
            .task(id: state.retryAllowedAt) {
                currentDate = Date()
                guard let deadline = state.retryAllowedAt else { return }
                do {
                    // One wake-up at the deadline; repeat only if the wall clock moved back.
                    while deadline > Date() {
                        try await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
                    }
                    currentDate = Date()
                } catch {
                    // SwiftUI cancels this task when its ID changes or the screen disappears.
                }
            }
    }

    private func content(cooldownActive: Bool) -> some View {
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
                        controls(cooldownActive: cooldownActive).id("search.controls")
                        searchContent(cooldownActive: cooldownActive)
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

    private func controls(cooldownActive: Bool) -> some View {
        VStack(alignment: .leading, spacing: SearchLayout.medium) {
            VStack(alignment: .leading, spacing: SearchLayout.extraSmall) {
                Text("Repository keyword")
                    .font(.subheadline)
                TextField("", text: $query)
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
            HStack(spacing: SearchLayout.medium) {
                ProgressView()
                    .frame(width: SearchLayout.progressSize, height: SearchLayout.progressSize)
                statusText("Searching for “\(query)”…", identifier: "search.loading")
            }
        case .results(let query, let repositories, let incomplete):
            statusText("Results for “\(query)”", identifier: "search.results")
            if incomplete { incompleteNotice }
            ForEach(repositories) { repository in
                RepositoryRow(repository: repository)
            }
        case .empty(let query, let incomplete):
            if incomplete {
                statusText("No repositories returned for “\(query)”.", identifier: "search.empty")
                incompleteNotice
            } else {
                statusText("No repositories found for “\(query)”.", identifier: "search.empty")
            }
        case .failure(let query, let failure):
            VStack(alignment: .leading, spacing: SearchLayout.small) {
                statusText("Couldn’t search for “\(query)”", identifier: "search.error")
                failureMessage(failure)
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

    @ViewBuilder
    private func failureMessage(_ failure: SearchFailure) -> some View {
        switch failure {
        case .connectivity:
            Text("Couldn’t connect to GitHub. Check your connection and try again.")
        case .timeout:
            Text("GitHub took too long to respond. Try again.")
        case .invalidResponse:
            Text("GitHub returned a response we couldn’t read. Try again.")
        case .http(let status):
            if status >= 500 {
                Text("GitHub is temporarily unavailable. Try again.")
            } else {
                Text("GitHub couldn’t process this search. Check your query and try again.")
            }
        case .rateLimited(let retryAt):
            Text(
                "GitHub’s request limit was reached. Try again after \(retryAt.formatted(date: .omitted, time: .standard))."
            )
        case .unexpected:
            Text("The search couldn’t be completed. Try again.")
        }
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
    SearchScreen(state: SearchUiState(), query: .constant(""), onSubmit: {}, onRetry: {})
}

#Preview("Results") {
    SearchScreen(
        state: SearchUiState(
            query: "swift",
            status: .results(query: "swift", repositories: SampleRepositorySearch.repositories)
        ),
        query: .constant("swift"), onSubmit: {}, onRetry: {}
    )
}

#Preview("Failure") {
    SearchScreen(
        state: SearchUiState(
            query: "swift", status: .failure(query: "swift", failure: .connectivity)),
        query: .constant("swift"), onSubmit: {}, onRetry: {}
    )
}
