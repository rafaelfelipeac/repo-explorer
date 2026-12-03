import SwiftUI

@MainActor
struct SearchOptionsControls: View {
    let options: SearchOptions
    let onSort: @MainActor @Sendable (SearchSort) -> Void
    let onLanguage: @MainActor @Sendable (SearchLanguage?) -> Void

    @Environment(\.dynamicTypeSize) private var textSize
    @State private var showLanguage = false
    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(spacing: AppLayout.small) { buttons }
            } else {
                HStack(spacing: AppLayout.small) { buttons }
            }
        }
        .sheet(isPresented: $showLanguage) {
            LanguageFilterSheet(initial: options.language, onApply: onLanguage)
                .presentationDetents(textSize.isAccessibilitySize ? [.large] : [.medium, .large])
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Menu {
            Picker("Sort", selection: Binding(get: { options.sort }, set: onSort)) {
                Text("Best match").tag(SearchSort.bestMatch)
                Text("Most stars").tag(SearchSort.stars)
                Text("Recently updated").tag(SearchSort.updated)
            }
        } label: {
            Text("Sort: \(options.sort.localizedTitle)")
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("search.sort")

        Button {
            showLanguage = true
        } label: {
            Text("Language: \(options.language?.name ?? String(localized: "Any"))")
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("search.language")
    }
}

extension SearchSort {
    fileprivate var localizedTitle: String {
        switch self {
        case .bestMatch: String(localized: "Best match")
        case .stars: String(localized: "Most stars")
        case .updated: String(localized: "Recently updated")
        }
    }
}

@MainActor
private struct LanguageFilterSheet: View {
    let onApply: @MainActor @Sendable (SearchLanguage?) -> Void

    @State private var input: String
    @State private var invalid = false
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    init(
        initial: SearchLanguage?, onApply: @escaping @MainActor @Sendable (SearchLanguage?) -> Void
    ) {
        _input = State(initialValue: initial?.name ?? "")
        self.onApply = onApply
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Language name", text: $input)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($focused)
                    .onSubmit(apply)
                    .accessibilityIdentifier("search.language.input")

                Text("Leave blank for any language. Examples: Swift, C++, Common Lisp.")
                    .font(.footnote)

                if invalid {
                    Text(
                        "Language names cannot contain quotes, backslashes, or control characters."
                    )
                    .accessibilityIdentifier("search.language.validation")
                }
            }
            .navigationTitle("Language")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                        .accessibilityIdentifier("search.language.cancel")
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply", action: apply)
                        .accessibilityIdentifier("search.language.apply")
                }
            }
            .onChange(of: input) { _, _ in invalid = false }
            .onAppear { focused = true }
        }
    }

    private func apply() {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let language = SearchLanguage(trimmed)

        guard trimmed.isEmpty || language != nil else {
            invalid = true
            return
        }

        onApply(language)
        dismiss()
    }
}
