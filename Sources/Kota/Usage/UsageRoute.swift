// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// The route that actually answered, rather than the user's routing preference.
enum UsageRoute: String, Codable, Sendable {
    case endpoint
    case statusLine
    case desktopSession
    case appServer
    case languageServer
    case antigravityCLI

    var title: String {
        switch self {
        case .endpoint: .localized("Usage endpoint")
        case .statusLine: .localized("Claude Code status line")
        case .desktopSession: .localized("Desktop app session")
        case .appServer: .localized("Codex app server")
        case .languageServer: .localized("Local language server")
        case .antigravityCLI: "agy"
        }
    }

    static func soleRoute(for account: AccountKey) -> UsageRoute? {
        switch account.provider {
        case .claudeCode, .codex, .antigravity: nil
        case .gemini, .copilot, .cursor: .endpoint
        }
    }
}

extension ProviderUsage {
    func recording(_ route: UsageRoute, after earlier: [ConnectionDiagnostic.Attempt] = []) -> Self {
        var result = self
        result.origin = reportsSomething ? route : nil
        result.attempts = earlier + [.init(route: route, state: state)]
        return result
    }

    func recordingSoleRoute() -> Self {
        guard attempts.isEmpty, let route = origin ?? UsageRoute.soleRoute(for: account) else { return self }
        return recording(route)
    }
}
