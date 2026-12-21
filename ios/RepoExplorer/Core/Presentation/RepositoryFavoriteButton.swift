import SwiftUI

struct RepositoryFavoriteButton: View {
    let repository: RepositorySummary
    let state: RepositoryFavoriteState
    let onSetSaved: @MainActor @Sendable (Bool) -> Void

    private var saved: Bool {
        if case .ready(let saved, _, _) = state { return saved }
        return false
    }

    private var pending: Bool {
        if case .ready(_, let pending, _) = state { return pending }
        return false
    }

    private var enabled: Bool {
        if case .ready = state { return !pending }
        return false
    }

    var body: some View {
        Button {
            onSetSaved(!saved)
        } label: {
            ZStack {
                Image(systemName: saved ? "star.fill" : "star")
                    .opacity(pending ? 0.3 : 1)

                if pending || state == .loading {
                    ProgressView()
                }
            }
            .frame(minWidth: AppLayout.favoriteTarget, minHeight: AppLayout.favoriteTarget)
        }
        .buttonStyle(.borderless)
        .disabled(!enabled)
        .accessibilityLabel(label)
        .accessibilityValue(value)
        .accessibilityIdentifier("favorite.\(repository.id)")
    }

    private var label: Text {
        switch state {
        case .loading: Text("Loading favorite status")
        case .unavailable: Text("Favorite status unavailable")
        case .ready:
            saved
                ? Text("Remove \(repository.owner)/\(repository.name) from favorites")
                : Text("Save \(repository.owner)/\(repository.name) to favorites")
        }
    }

    private var value: Text {
        if pending { return Text("Saving changes") }

        switch state {
        case .loading: return Text("Loading")
        case .unavailable: return Text("Unavailable")
        case .ready: return saved ? Text("Saved") : Text("Not saved")
        }
    }
}

struct RepositoryFavoriteFeedback: View {
    let state: RepositoryFavoriteState
    let onRetry: @MainActor @Sendable () -> Void

    var body: some View {
        switch state {
        case .unavailable:
            VStack(alignment: .leading, spacing: AppLayout.small) {
                Text("Couldn’t load favorites.")
                Button("Retry favorites", action: onRetry)
                    .accessibilityIdentifier("favorites.read.retry")
            }
        case .ready(_, _, true):
            Text("Couldn’t update favorite. Your previous choice is unchanged. Try again.")
                .foregroundStyle(.primary)
                .accessibilityIdentifier("favorite.error")
        default: EmptyView()
        }
    }
}
