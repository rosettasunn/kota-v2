// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Actions for the credential or tool that this account actually uses.
enum ConnectionRemedy: Equatable {
    case signIn
    case connectStatusLine
    case openApp(String)
    case copyCommand(String)
    case retry
    case help

    static func forReason(_ reason: ProviderUsage.Unavailability, account: AccountKey) -> Self? {
        switch reason {
        case .loading, .awaitingResponse: return nil
        case .notConnected: return .connectStatusLine
        case .claudeSignInRequired, .claudeLoginExpired: return .copyCommand("claude auth login")
        case .signInRequired: return .copyCommand("codex login")
        case .claudeDesktopNotSignedIn, .claudeDesktopSessionExpired: return .openApp("Claude")
        case .cursorSignInRequired, .cursorLoginExpired: return .openApp("Grok Build")
        case .antigravityNotRunning, .antigravityNotAnswering: return .openApp("Antigravity")
        case .notSignedIn, .signedOut: return .signIn
        case .claudeDesktopKeyRefused, .cursorKeyRefused, .unreachable, .rateLimited,
             .serverError, .codexServerFailed: return .retry
        default: return .help
        }
    }

    var title: String {
        switch self {
        case .signIn: .localized("Sign in again…")
        case .connectStatusLine: .localized("Connect status line")
        case .openApp(let name): .localized("Open \(name)")
        case .copyCommand: .localized("Copy login command")
        case .retry: .localized("Retry")
        case .help: .localized("Setup help")
        }
    }

    static func bundleNames(for app: String) -> [String] {
        app == "Grok Build" ? ["Grok Build", "Cursor"] : [app]
    }

    static func helpURL(for provider: Provider) -> URL {
        let page = switch provider {
        case .claudeCode: "claude-code"
        case .codex: "codex"
        case .antigravity: "antigravity"
        case .gemini: "gemini"
        case .copilot: "copilot"
        case .cursor: "cursor"
        }
        return URL(string: "https://github.com/qunqin24/Pulse/blob/main/Docs/setup/\(page).md")!
    }
}
