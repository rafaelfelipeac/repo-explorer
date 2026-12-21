import SwiftUI

struct RepositoryCard: View {
    let repository: RepositorySummary
    let favorite: RepositoryFavoriteState
    let onSelect: @MainActor @Sendable (Int64) -> Void
    let onSetFavorite: @MainActor @Sendable (RepositorySummary, Bool) -> Void
    let onRetryFavorites: @MainActor @Sendable () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.small) {
            HStack(alignment: .top, spacing: AppLayout.small) {
                Button {
                    onSelect(repository.id)
                } label: {
                    RepositoryRow(repository: repository)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("repository.\(repository.id)")

                RepositoryFavoriteButton(repository: repository, state: favorite) {
                    onSetFavorite(repository, $0)
                }
            }

            RepositoryFavoriteFeedback(state: favorite, onRetry: onRetryFavorites)
        }
        .padding(AppLayout.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: AppLayout.cornerRadius))
        .accessibilityElement(children: .contain)
    }
}
