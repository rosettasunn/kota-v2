// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

typealias UsageFetch = @Sendable () async -> ProviderUsage

@MainActor
protocol UsageServiceFactory {
    func codexResetCredits() async -> CodexResetCreditsReading
    func codexAccountUsage() async -> CodexAccountUsage?
    func storedKey(for provider: Provider) -> String?
    func fetch(for account: AccountKey, key: String?) -> UsageFetch
}

extension UsageServiceFactory {
    func codexResetCredits() async -> CodexResetCreditsReading { .init(summary: .unreported, expiring: nil) }
    func codexAccountUsage() async -> CodexAccountUsage? { nil }
}

@MainActor
final class LiveUsageServices: UsageServiceFactory {
    private let settings: AppSettings
    private let codex: CodexUsageService
    private let claudeCode = ClaudeCodeUsageService()
    private let antigravity = AntigravityUsageService()
    private let cursor = CursorUsageService()

    init(settings: AppSettings, appServer: CodexAppServer) {
        self.settings = settings
        codex = CodexUsageService(server: appServer)
    }

    func storedKey(for provider: Provider) -> String? {
        guard provider.keepsOwnCredential else { return nil }
        return APIKeyStore.key(for: provider)
    }

    func codexResetCredits() async -> CodexResetCreditsReading {
        await CodexAccountUsageService(server: codex.server).resetCredits()
    }

    func codexAccountUsage() async -> CodexAccountUsage? {
        await CodexAccountUsageService(server: codex.server).fetch()
    }

    func fetch(for account: AccountKey, key: String?) -> UsageFetch {
        let source = settings.source(for: account)
        switch account.provider {
        case .claudeCode:
            let claudeCode = self.claudeCode
            return { await claudeCode.fetch(source: source) }
        case .codex:
            let codex = self.codex
            return { await codex.fetch(source: source) }
        case .antigravity:
            let antigravity = self.antigravity
            return { await antigravity.fetch(source: source) }
        case .gemini:
            return { await GeminiUsageService.fetch() }
        case .copilot:
            let service = CopilotUsageService(token: key)
            return { await service.fetch() }
        case .cursor:
            let cursor = self.cursor
            return { await cursor.fetch() }
        }
    }
}
