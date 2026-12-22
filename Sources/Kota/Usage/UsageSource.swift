// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Which route a provider's figures are read by.
enum UsageSource: String, CaseIterable, Identifiable, Sendable {
    case automatic
    case endpoint
    case tooling
    case desktopApp

    var id: String { rawValue }

    static func options(for account: AccountKey) -> [UsageSource] {
        switch account.provider {
        case .antigravity: [.automatic, .tooling, .desktopApp]
        case .claudeCode: [.automatic, .endpoint, .tooling, .desktopApp]
        case .codex: [.automatic, .endpoint, .tooling]
        case .gemini, .copilot, .cursor: [.automatic]
        }
    }

    var title: String {
        switch self {
        case .automatic: .localized("Automatic")
        case .endpoint: .localized("Usage endpoint")
        case .tooling: .localized("Provider tooling")
        case .desktopApp: .localized("Desktop app")
        }
    }

    func title(for provider: Provider) -> String {
        if self == .tooling, provider == .antigravity { return .localized("CLI") }
        return title
    }

    func detail(for provider: Provider) -> String {
        if self == .automatic, provider == .antigravity {
            return .localized("Reads Antigravity while it is open, else the agy CLI.")
        }
        switch (self, provider) {
        case (.automatic, _):
            return .localized("Use the endpoint when possible, the other route when not.")
        case (.endpoint, .claudeCode):
            return .localized("Reads your account's limits with the login Claude Code saved.")
        case (.endpoint, .codex):
            return .localized("Reads your account's limits with the login Codex saved.")
        case (.tooling, .claudeCode):
            return .localized("Uses whatever Claude Code last reported to its status line.")
        case (.tooling, .codex):
            return .localized("Asks the Codex app server, which signs in on its own.")
        case (.desktopApp, .claudeCode):
            return .localized("Uses the session the Claude desktop app is signed in with.")
        case (.tooling, .antigravity):
            return .localized("Asks the agy CLI, using the login it already saved.")
        case (.desktopApp, .antigravity), (.endpoint, .antigravity):
            return .localized("Asks the language server Antigravity runs while it is open.")
        default:
            return .localized("Use the endpoint when possible, the other route when not.")
        }
    }
}

/// How often Pulse asks the providers for fresh figures.
enum RefreshInterval: Int, CaseIterable, Identifiable, Sendable {
    case automatic = 0
    case halfMinute = 30
    case minute = 60
    case twoMinutes = 120
    case fiveMinutes = 300
    case tenMinutes = 600
    case thirtyMinutes = 1800

    static let `default` = RefreshInterval.automatic

    var id: Int { rawValue }
    var seconds: TimeInterval? { self == .automatic ? nil : TimeInterval(rawValue) }

    var title: String {
        if self == .automatic { return .localized("Automatic") }
        if rawValue < 60 { return .localized("\("\(rawValue)") seconds") }
        let minutes = rawValue / 60
        return minutes == 1
            ? .localized("1 minute")
            : .localized("\("\(minutes)") minutes")
    }
}

/// How a limit's bar is drawn in the menu and settings.
enum UsageBarStyle: String, CaseIterable, Identifiable, Sendable {
    case continuous
    case segmented

    static let `default` = UsageBarStyle.continuous

    var id: String { rawValue }

    var title: String {
        switch self {
        case .continuous: .localized("Continuous")
        case .segmented: .localized("Segmented")
        }
    }
}
