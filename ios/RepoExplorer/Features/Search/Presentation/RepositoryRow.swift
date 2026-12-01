import SwiftUI

struct RepositoryRow: View {
    let repository: RepositorySummary

    var body: some View {
        VStack(alignment: .leading, spacing: SearchLayout.extraSmall) {
            Text(verbatim: repository.name)
                .font(.title3)
                .accessibilityAddTraits(.isHeader)
            Text("Owner: \(repository.owner)")
                .font(.subheadline)
            if let description = repository.description {
                Text(verbatim: description)
                    .font(.subheadline)
            }
            if let language = repository.language {
                Text("Language: \(language)")
            }
            Text("Stars: \(repository.stars.formatted())")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SearchLayout.large)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: SearchLayout.cornerRadius))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("repository.\(repository.id)")
    }
}
