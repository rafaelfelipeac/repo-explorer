import SwiftUI

@MainActor
struct RootView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Repo Explorer")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("welcome.title")

                Text("Discover GitHub repositories and keep your favorites close.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("welcome.description")
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    RootView()
}
