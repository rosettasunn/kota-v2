// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// The local coding agents tracked by Token Spend (matching the 6 core providers).
enum SpendAgent: String, CaseIterable, Identifiable, Sendable {
    case claudeCode
    case codex
    case openCode
    case gemini
    case antigravityCLI
    case antigravityIDE
    case antigravity
    case dsh
    case cursor
    case copilot

    var id: String { rawValue }

    var sourceID: String {
        switch self {
        case .claudeCode: "claude"
        case .codex: "codex"
        case .openCode: "opencode"
        case .gemini: "gemini"
        case .antigravityCLI: "antigravity-cli"
        case .antigravityIDE: "antigravity-ide"
        case .antigravity: "antigravity"
        case .dsh: "dsh"
        case .cursor: "cursor"
        case .copilot: "copilot"
        }
    }

    var displayName: String {
        switch self {
        case .claudeCode: "Claude Code"
        case .codex: "Codex"
        case .openCode: "OpenCode"
        case .gemini: "Gemini CLI"
        case .antigravityCLI: "Antigravity CLI"
        case .antigravityIDE: "Antigravity IDE"
        case .antigravity: "Antigravity (export)"
        case .dsh: "DeepSeek Harness"
        case .cursor: "Cursor"
        case .copilot: "GitHub Copilot"
        }
    }

    var iconProvider: Provider? {
        switch self {
        case .claudeCode: .claudeCode
        case .codex: .codex
        case .gemini: .gemini
        case .antigravityCLI, .antigravityIDE, .antigravity: .antigravity
        case .cursor: .cursor
        case .copilot: .copilot
        case .openCode, .dsh: nil
        }
    }

    var priceVendor: String? {
        self == .openCode ? "opencode-go" : nil
    }

    var iconResource: String? {
        if let iconProvider { return iconProvider.iconResource }
        switch self {
        case .openCode: return "opencode"
        case .dsh: return "deepseek"
        default: return nil
        }
    }

    /// Native JSONL transcript providers read directly by `UsageLedgerReader`.
    var provider: Provider? {
        switch self {
        case .claudeCode: .claudeCode
        case .codex: .codex
        default: nil
        }
    }

    var requiresUsageExport: Bool {
        self == .cursor || self == .antigravity
    }

    var reportsTokenCounts: Bool { true }
    var reportsCacheReads: Bool { true }
    var hasCapturedValidation: Bool { self == .claudeCode || self == .codex || self == .openCode }
    var isLegacy: Bool { self == .claudeCode || self == .codex || self == .openCode }

    private static var home: URL { URL(fileURLWithPath: NSHomeDirectory()) }
    private static var environment: [String: String] { ProcessInfo.processInfo.environment }

    func inputs(home: URL, environment: [String: String]) -> [URL] {
        guard !Task.isCancelled else { return [] }
        switch self {
        case .claudeCode:
            return [home.appending(path: ".claude/projects")]
        case .codex:
            return [home.appending(path: ".codex/sessions"), home.appending(path: ".codex/archived_sessions")]
        case .openCode:
            return [home.appending(path: ".local/share/opencode/opencode.db")]
        default:
            return AgentRecordReaders.inputs(client: sourceID, home: home, environment: environment)
        }
    }

    func stores(home: URL, environment: [String: String]) -> [URL] {
        inputs(home: home, environment: environment)
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    var stores: [URL] { stores(home: Self.home, environment: Self.environment) }
    var store: URL? { stores.first }

    static var present: [SpendAgent] { present(home: home, environment: environment) }

    static func present(home: URL, environment: [String: String]) -> [SpendAgent] {
        allCases.filter { !$0.stores(home: home, environment: environment).isEmpty }
    }
}
