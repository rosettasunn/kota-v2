// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// The 6 core LLM coding providers Pulse tracks.
enum Provider: String, CaseIterable, Identifiable, Codable, Sendable {
    case claudeCode
    case codex
    case antigravity
    case gemini
    case copilot
    case cursor

    static let builtIn = allCases

    enum Billing: String, Sendable, CaseIterable {
        case subscription
        case api
    }

    var billing: Billing { .subscription }
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claudeCode: "Claude Code"
        case .codex: "Codex"
        case .antigravity: "Antigravity"
        case .gemini: "Gemini CLI"
        case .copilot: "GitHub Copilot"
        case .cursor: "Cursor"
        }
    }

    var iconResource: String {
        switch self {
        case .claudeCode: "claude"
        case .codex: "openai"
        case .antigravity: "antigravity"
        case .gemini: "geminicli"
        case .copilot: "github"
        case .cursor: "cursor"
        }
    }

    /// Whether this provider leaves native JSONL transcripts read by `UsageLedgerReader`.
    var keepsLocalTranscripts: Bool {
        self == .claudeCode || self == .codex
    }

    /// Whether a spending history can be shown in Account Settings.
    var providesHistory: Bool {
        keepsLocalTranscripts
    }

    var hasSourceChoice: Bool {
        UsageSource.options(for: AccountKey(self)).count > 1
    }

    var statedRoute: (name: String, note: String)? {
        if hasSourceChoice { return nil }
        switch self {
        case .cursor:
            return (String.localized("Grok Build's own login"),
                    String.localized("Uses the login Grok Build already saved."))
        case .gemini:
            return (String.localized("Gemini CLI's own login"),
                    String.localized("Uses the login Gemini CLI already saved. Using Gemini CLI renews it."))
        case .copilot:
            return (String.localized("GitHub account"),
                    String.localized("Uses the GitHub account you sign in to below."))
        case .claudeCode, .codex, .antigravity:
            return nil
        }
    }

    var usesAPIKey: Bool { false }
    var spendingIsWatchedLocally: Bool { true }
    var reportsSpendableBalance: Bool { false }
    var keepsOwnCredential: Bool { self == .copilot }
}
