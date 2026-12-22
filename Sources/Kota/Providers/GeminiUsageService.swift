// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Gemini CLI's quota: reads `~/.gemini/oauth_creds.json` and queries Google's
/// `loadCodeAssist` and `retrieveUserQuota` endpoints.
enum GeminiUsageService {
    static let loadCodeAssistEndpoint = URL(string: "https://cloudcode-pa.googleapis.com/v1internal:loadCodeAssist")!
    static let quotaEndpoint = URL(string: "https://cloudcode-pa.googleapis.com/v1internal:retrieveUserQuota")!

    struct HTTPReply: Sendable {
        let status: Int
        let data: Data
    }

    enum Outcome<Value: Sendable>: Sendable {
        case success(Value)
        case failure(ProviderUsage.Unavailability)
    }

    static func fetch(
        home: URL = URL(fileURLWithPath: ProviderInputs.current.home()),
        session: URLSession? = nil,
        now: Date = ProviderInputs.current.now()
    ) async -> ProviderUsage {
        let folder = home.appendingPathComponent(".gemini", isDirectory: true)

        if let settings = try? Data(contentsOf: folder.appendingPathComponent("settings.json")),
           !usesGoogleLogin(settings) {
            return .unavailable(.gemini, reason: .localLoginMissing)
        }

        guard let saved = try? Data(contentsOf: folder.appendingPathComponent("oauth_creds.json")) else {
            return .unavailable(.gemini, reason: .localLoginMissing)
        }
        let token: String
        switch accessToken(from: saved, now: now) {
        case .failure(let reason): return .unavailable(.gemini, reason: reason)
        case .success(let value): token = value
        }

        var codeAssist = CodeAssist()
        switch await send(post(loadCodeAssistEndpoint, token: token, body: [
            "metadata": ["ideType": "GEMINI_CLI", "pluginType": "GEMINI"],
        ]), session: session) {
        case .success(let reply) where reply.status == 401:
            return .unavailable(.gemini, reason: .localLoginExpired)
        case .success(let reply) where !(200..<300).contains(reply.status)
            && saysUnsupported(String(decoding: reply.data, as: UTF8.self)):
            return .unavailable(.gemini, reason: .noPlan)
        case .success(let reply) where (200..<300).contains(reply.status):
            codeAssist = Self.codeAssist(from: reply.data)
        default:
            break
        }

        let body: [String: Any] = codeAssist.project.map { ["project": $0] } ?? [:]
        switch await send(post(quotaEndpoint, token: token, body: body), session: session) {
        case .failure(let reason):
            return .unavailable(.gemini, reason: reason)
        case .success(let reply):
            switch quota(reply, unsupportedClient: codeAssist.unsupportedClient) {
            case .failure(let reason): return .unavailable(.gemini, reason: reason)
            case .success(let data): return reading(from: data, plan: codeAssist.plan, now: now)
            }
        }
    }

    static func usesGoogleLogin(_ settings: Data) -> Bool {
        guard let json = try? JSONSerialization.jsonObject(with: settings) as? [String: Any] else { return true }
        let nested = ((json["security"] as? [String: Any])?["auth"] as? [String: Any])?["selectedType"] as? String
        let selected = nested ?? json["selectedAuthType"] as? String
        return !["gemini-api-key", "api-key", "vertex-ai"].contains(selected ?? "")
    }

    static func accessToken(from data: Data, now: Date = ProviderInputs.current.now()) -> Outcome<String> {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .failure(.localLoginMissing)
        }
        guard let token = (json["access_token"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !token.isEmpty
        else { return .failure(.localLoginExpired) }
        if let milliseconds = (json["expiry_date"] as? NSNumber)?.doubleValue,
           Date(timeIntervalSince1970: milliseconds / 1000) <= now {
            return .failure(.localLoginExpired)
        }
        return .success(token)
    }

    struct CodeAssist: Equatable {
        var project: String?
        var plan: String?
        var unsupportedClient = false
    }

    static func codeAssist(from data: Data) -> CodeAssist {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return CodeAssist() }

        let companion = json["cloudaicompanionProject"]
        let rawProject = companion as? String
            ?? (companion as? [String: Any]).flatMap { $0["id"] as? String ?? $0["projectId"] as? String }
        let project = rawProject?.trimmingCharacters(in: .whitespacesAndNewlines)

        let paid = (json["paidTier"] as? [String: Any])?["name"] as? String
        let current = (json["currentTier"] as? [String: Any])?["name"] as? String
        let plan = [paid, current]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }

        let ineligible = json["ineligibleTiers"] as? [[String: Any]] ?? []
        let unsupported = paid == nil && json["currentTier"] == nil && ineligible.contains { tier in
            [tier["reasonCode"], tier["reasonMessage"]].compactMap { $0 as? String }.contains(where: saysUnsupported)
        }

        return CodeAssist(project: project?.isEmpty == false ? project : nil, plan: plan, unsupportedClient: unsupported)
    }

    static func saysUnsupported(_ text: String) -> Bool {
        let text = text.lowercased()
        return text.contains("unsupported_client") || text.contains("ineligibletiererror")
    }

    static func quota(_ reply: HTTPReply, unsupportedClient: Bool) -> Outcome<Data> {
        if reply.status == 403 {
            let body = String(decoding: reply.data, as: UTF8.self)
            if unsupportedClient || saysUnsupported(body) { return .failure(.noPlan) }
        }
        switch reply.status {
        case 200..<300: return .success(reply.data)
        case 401, 403: return .failure(.localLoginExpired)
        case 429: return .failure(.rateLimited)
        case 500..<600: return .failure(.serverError)
        default: return .failure(.unreadableReply)
        }
    }

    private struct Reply: Decodable {
        struct Bucket: Decodable {
            let modelId: String?
            let remainingFraction: Double?
            let resetTime: String?
        }
        let buckets: [Bucket]?
    }

    static func reading(from data: Data, plan: String? = nil, now: Date = ProviderInputs.current.now()) -> ProviderUsage {
        guard let reply = try? JSONDecoder().decode(Reply.self, from: data), let buckets = reply.buckets else {
            return .unavailable(.gemini, reason: .unreadableReply)
        }

        var least: [String: (remaining: Double, resetsAt: String?)] = [:]
        for bucket in buckets {
            guard let model = bucket.modelId?.trimmingCharacters(in: .whitespaces), !model.isEmpty,
                  let remaining = bucket.remainingFraction, remaining.isFinite, (0...1).contains(remaining)
            else { continue }
            if let known = least[model], known.remaining <= remaining { continue }
            least[model] = (remaining, bucket.resetTime)
        }

        let windows = least.keys.sorted().compactMap { model -> UsageWindow? in
            guard let entry = least[model] else { return nil }
            return UsageWindow(
                id: "gemini.\(model)",
                kind: .daily,
                scope: model,
                usedFraction: 1 - entry.remaining,
                windowSeconds: 86_400,
                resetsAt: parseISO8601(entry.resetsAt),
                reportsLength: false,
                isExhausted: entry.remaining <= 0
            )
        }

        guard !windows.isEmpty else { return .unavailable(.gemini, reason: .noLimitsReported) }
        return ProviderUsage(
            account: AccountKey(.gemini),
            windows: windows,
            observedAt: now,
            state: .live,
            plan: plan,
            creditBalance: nil
        )
    }

    private static func send(_ request: URLRequest, session: URLSession?) async -> Outcome<HTTPReply> {
        let client = session ?? NetworkSession.shared
        do {
            let (data, response) = try await client.recordedData(for: request)
            guard let http = response as? HTTPURLResponse else { return .failure(.unreachable) }
            return .success(HTTPReply(status: http.statusCode, data: data))
        } catch {
            return .failure(.unreachable)
        }
    }

    private static func post(_ url: URL, token: String, body: [String: Any]) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        return request
    }

    private static func parseISO8601(_ value: String?) -> Date? {
        guard let value, !value.isEmpty else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) { return date }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: value)
    }
}
