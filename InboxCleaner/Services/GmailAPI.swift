import Foundation

enum GmailAPIError: LocalizedError {
    case http(status: Int)

    var errorDescription: String? {
        switch self {
        case .http(let status):
            return "Gmail request failed (HTTP \(status))."
        }
    }
}

/// Thin async client for the handful of Gmail REST endpoints the app needs.
/// Only message *metadata* (headers) is ever requested — bodies never leave
/// Google's servers, which keeps the privacy story simple and honest.
struct GmailAPI {
    let tokenProvider: @Sendable () async throws -> String

    private static let base = URL(string: "https://gmail.googleapis.com/gmail/v1/users/me")!

    // MARK: - Endpoints

    /// IDs of the most recent inbox messages, up to `limit`.
    func listInboxMessageIDs(limit: Int) async throws -> [String] {
        struct ListResponse: Decodable {
            struct Ref: Decodable { let id: String }
            let messages: [Ref]?
            let nextPageToken: String?
        }

        var ids: [String] = []
        var pageToken: String?
        repeat {
            var items = [
                URLQueryItem(name: "q", value: "in:inbox"),
                URLQueryItem(name: "maxResults", value: String(min(500, limit - ids.count))),
            ]
            if let pageToken {
                items.append(URLQueryItem(name: "pageToken", value: pageToken))
            }
            let page: ListResponse = try await get(path: "messages", query: items)
            ids.append(contentsOf: (page.messages ?? []).map(\.id))
            pageToken = page.nextPageToken
        } while pageToken != nil && ids.count < limit
        return ids
    }

    /// Header metadata for each message, fetched with bounded concurrency.
    func fetchMetadata(ids: [String]) async throws -> [MessageMeta] {
        var results: [MessageMeta] = []
        results.reserveCapacity(ids.count)

        try await withThrowingTaskGroup(of: MessageMeta.self) { group in
            var pending = ids.makeIterator()
            var inFlight = 0
            func addNext() {
                if let id = pending.next() {
                    inFlight += 1
                    group.addTask { try await metadata(for: id) }
                }
            }
            for _ in 0..<8 { addNext() }
            while inFlight > 0 {
                if let meta = try await group.next() {
                    results.append(meta)
                }
                inFlight -= 1
                addNext()
            }
        }
        return results
    }

    /// Adds/removes labels on up to 1000 messages per request. Archiving is
    /// `remove INBOX`; trashing is `add TRASH, remove INBOX` — the app never
    /// permanently deletes anything.
    func batchModify(ids: [String], addLabelIDs: [String], removeLabelIDs: [String]) async throws {
        struct Body: Encodable {
            let ids: [String]
            let addLabelIds: [String]
            let removeLabelIds: [String]
        }
        for chunk in ids.chunked(into: 1000) {
            let body = Body(ids: chunk, addLabelIds: addLabelIDs, removeLabelIds: removeLabelIDs)
            var request = URLRequest(url: Self.base.appendingPathComponent("messages/batchModify"))
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
            try await send(request)
        }
    }

    // MARK: - Response mapping

    private func metadata(for id: String) async throws -> MessageMeta {
        struct MessageResponse: Decodable {
            struct Payload: Decodable {
                struct Header: Decodable {
                    let name: String
                    let value: String
                }
                let headers: [Header]?
            }
            let id: String
            let labelIds: [String]?
            let internalDate: String?
            let payload: Payload?
        }

        let query = [
            URLQueryItem(name: "format", value: "metadata"),
            URLQueryItem(name: "metadataHeaders", value: "From"),
            URLQueryItem(name: "metadataHeaders", value: "Subject"),
            URLQueryItem(name: "metadataHeaders", value: "List-Unsubscribe"),
        ]
        let message: MessageResponse = try await get(path: "messages/\(id)", query: query)

        var headers: [String: String] = [:]
        for header in message.payload?.headers ?? [] {
            headers[header.name.lowercased()] = header.value
        }
        let (name, email) = Self.parseFrom(headers["from"] ?? "unknown")
        let millis = Double(message.internalDate ?? "") ?? 0

        return MessageMeta(
            id: message.id,
            senderName: name,
            senderEmail: email,
            subject: headers["subject"] ?? "(no subject)",
            date: Date(timeIntervalSince1970: millis / 1000),
            labelIDs: message.labelIds ?? [],
            unsubscribeURL: Self.parseUnsubscribe(headers["list-unsubscribe"])
        )
    }

    /// "Jane Doe <jane@example.com>" → ("Jane Doe", "jane@example.com")
    static func parseFrom(_ raw: String) -> (name: String, email: String) {
        if let open = raw.lastIndex(of: "<"), let close = raw.lastIndex(of: ">"), open < close {
            let email = String(raw[raw.index(after: open)..<close])
                .trimmingCharacters(in: .whitespaces).lowercased()
            let name = String(raw[..<open])
                .trimmingCharacters(in: .whitespaces)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            return (name.isEmpty ? email : name, email)
        }
        let email = raw.trimmingCharacters(in: .whitespaces).lowercased()
        return (email, email)
    }

    /// Extracts the first https link from a List-Unsubscribe header, e.g.
    /// "<mailto:unsub@x.com>, <https://x.com/unsub?u=1>".
    static func parseUnsubscribe(_ raw: String?) -> URL? {
        guard let raw else { return nil }
        for part in raw.split(separator: ",") {
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("<"), trimmed.hasSuffix(">") else { continue }
            let inner = String(trimmed.dropFirst().dropLast())
            if inner.lowercased().hasPrefix("https"), let url = URL(string: inner) {
                return url
            }
        }
        return nil
    }

    // MARK: - Transport

    private func get<T: Decodable>(path: String, query: [URLQueryItem]) async throws -> T {
        var components = URLComponents(
            url: Self.base.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = query
        let data = try await send(URLRequest(url: components.url!))
        return try JSONDecoder().decode(T.self, from: data)
    }

    @discardableResult
    private func send(_ request: URLRequest) async throws -> Data {
        var request = request
        let token = try await tokenProvider()
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw GmailAPIError.http(status: status) }
        return data
    }
}

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
