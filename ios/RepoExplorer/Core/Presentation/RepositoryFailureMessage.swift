import SwiftUI

struct RepositoryFailureMessage: View {
    let failure: RepositoryFailure

    var body: some View {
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
                Text("GitHub couldn’t complete this request.")
            }
        case .rateLimited(let retryAt):
            Text(
                "GitHub’s request limit was reached. Try again after \(retryAt.formatted(date: .omitted, time: .standard))."
            )
        case .unexpected:
            Text("The request couldn’t be completed. Try again.")
        }
    }
}
