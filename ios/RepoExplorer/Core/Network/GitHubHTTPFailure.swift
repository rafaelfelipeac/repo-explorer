import Foundation

enum GitHubHTTPFailure {
    static func map(_ response: HTTPURLResponse, data: Data, now: Date) -> RepositoryFailure {
        let status = response.statusCode
        let retryAfter = response.value(forHTTPHeaderField: "Retry-After")
        let primaryLimit = response.value(forHTTPHeaderField: "X-RateLimit-Remaining") == "0"
        let message = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.message

        let rateLimited =
            status == 429
            || (status == 403
                && (retryAfter != nil || primaryLimit
                    || message?.range(of: "rate limit", options: .caseInsensitive) != nil))

        guard rateLimited else { return .http(status: status) }

        var deadlines: [Date] = []

        if let retryAfter, let date = retryDate(retryAfter, now: now) { deadlines.append(date) }

        if primaryLimit,
            let reset = response.value(forHTTPHeaderField: "X-RateLimit-Reset"),
            let seconds = TimeInterval(reset)
        {
            deadlines.append(Date(timeIntervalSince1970: seconds))
        }

        let deadline =
            deadlines.filter {
                $0.timeIntervalSince1970.isFinite && $0 > now && $0 <= .distantFuture
            }.max() ?? now.addingTimeInterval(60)

        return .rateLimited(retryAt: deadline)
    }

    static func transport(_ error: any Error) throws -> RepositoryFailure {
        if Task.isCancelled || error is CancellationError
            || (error as? URLError)?.code == .cancelled
        {
            throw CancellationError()
        }

        if let failure = error as? RepositoryFailure { return failure }

        if error is DecodingError { return .invalidResponse }

        if let error = error as? URLError {
            switch error.code {
            case .timedOut: return .timeout
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost,
                .cannotConnectToHost, .dnsLookupFailed, .internationalRoamingOff,
                .dataNotAllowed, .callIsActive:
                return .connectivity

            default: return .unexpected
            }
        }

        return .unexpected
    }

    private static func retryDate(_ value: String, now: Date) -> Date? {
        if let seconds = TimeInterval(value), seconds.isFinite, seconds >= 0 {
            return now.addingTimeInterval(seconds)
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"

        return formatter.date(from: value)
    }

    private struct ErrorResponse: Decodable {
        let message: String?
    }
}
