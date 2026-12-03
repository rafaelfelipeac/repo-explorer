import SwiftUI

@MainActor
struct RetryCooldown<Content: View>: View {
    let retryAt: Date?
    @ViewBuilder let content: (Bool) -> Content

    @State private var currentDate = Date()
    var body: some View {
        content(retryAt.map { $0 > currentDate } ?? false)
            .task(id: retryAt) {
                currentDate = Date()

                guard let deadline = retryAt else { return }

                do {
                    while deadline > Date() {
                        try await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
                    }

                    currentDate = Date()
                } catch {
                    // SwiftUI cancels the wake-up when its deadline changes or the view disappears.
                }
            }
    }
}
