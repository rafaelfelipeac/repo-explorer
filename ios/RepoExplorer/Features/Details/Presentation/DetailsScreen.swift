import SwiftUI

@MainActor
struct DetailsScreen: View {
    let state: DetailsUiState
    let onRetry: @MainActor @Sendable () -> Void

    var favorite = RepositoryFavoriteState.loading
    var onRetryFavorites: @MainActor @Sendable () -> Void = {}

    var body: some View {
        RetryCooldown(retryAt: state.retryAllowedAt) { cooldownActive in
            ScrollView {
                VStack(alignment: .leading, spacing: AppLayout.large) {
                    switch state {

                    case .loading:
                        ProgressView()
                        Text("Loading repository…").accessibilityIdentifier("details.loading")

                    case .loaded(let repository, let source):
                        if source == .saved {
                            Text("Showing a previously saved snapshot. It may be out of date.")
                                .accessibilityIdentifier("details.offline")
                            Button("Retry", action: onRetry)
                                .buttonStyle(.borderedProminent)
                                .accessibilityIdentifier("details.offline.retry")
                        }

                        DetailsContent(repository: repository)
                        RepositoryFavoriteFeedback(state: favorite, onRetry: onRetryFavorites)

                    case .notFound:
                        Text("Repository not found")
                            .font(.headline)
                            .accessibilityIdentifier("details.notFound")
                        Text("This repository may have been removed or is no longer public.")

                    case .failure(let failure):
                        Text("Couldn’t load repository")
                            .font(.headline)
                            .accessibilityIdentifier("details.error")

                        RepositoryFailureMessage(failure: failure)

                        if state.canRetry {
                            Button("Retry", action: onRetry)
                                .buttonStyle(.borderedProminent)
                                .disabled(cooldownActive)
                                .accessibilityIdentifier("details.retry")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(AppLayout.screenPadding)
            }
            .accessibilityIdentifier("details.screen")
        }
    }
}

private struct DetailsContent: View {
    let repository: RepositorySummary

    @Environment(\.openURL) private var openURL
    @State private var openFailed = false
    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.extraSmall) {
            Text(verbatim: repository.name)
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("details.name")

            Text("Owner: \(repository.owner)").font(.title3)
        }

        if let description = repository.description { Text(verbatim: description) }

        Divider()

        VStack(alignment: .leading, spacing: AppLayout.small) {
            if let language = repository.language { Text("Language: \(language)") }
            Text("Stars: \(repository.stars.formatted())")
            Text("Forks: \(repository.forks.formatted())")
                .accessibilityIdentifier("details.forks")

            if let updated = repository.updatedAt {
                Text("Updated: \(updated.formatted(date: .abbreviated, time: .omitted))")
                    .accessibilityIdentifier("details.updated")
            }
        }

        Divider()

        if let url = repository.gitHubURL {
            Text(verbatim: url.absoluteString)
                .textSelection(.enabled)
                .accessibilityIdentifier("details.url")

            Button("Open on GitHub") {
                openFailed = false
                openURL(url) { accepted in openFailed = !accepted }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("details.openGitHub")

            if openFailed {
                Text("Couldn’t open the GitHub link. Try again.")
                    .accessibilityIdentifier("details.openFailed")
            }
        } else {
            Text("The GitHub link is unavailable.")
                .accessibilityIdentifier("details.linkUnavailable")
        }
    }
}

#Preview("Loading") { NavigationStack { DetailsScreen(state: .loading, onRetry: {}) } }
#Preview("Not found") { DetailsScreen(state: .notFound, onRetry: {}) }
#Preview("Failure") { DetailsScreen(state: .failure(.connectivity), onRetry: {}) }
