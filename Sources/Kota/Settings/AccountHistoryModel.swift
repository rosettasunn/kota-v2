// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation
import Observation

/// Holds local transcript history for the currently viewed account pane.
@MainActor
@Observable
final class AccountHistoryModel {
    private let store: UsageStore
    private let settings: AppSettings
    private let navigation: SettingsNavigation

    init(store: UsageStore, settings: AppSettings, navigation: SettingsNavigation) {
        self.store = store
        self.settings = settings
        self.navigation = navigation
    }

    var ledgers: [Provider: UsageLedger] = [:]
    var codexAccount: CodexAccountUsage?
    var sourceRevision = 0
    var loadingHistory: Provider?
    var historyReadID = UUID()

    var key: String {
        guard case .account(let account) = navigation.pane else { return "\(navigation.pane)" }
        let read = account.provider.keepsLocalTranscripts
            ? store.usage(for: account).observedAt?.timeIntervalSince1970 ?? 0 : 0
        return "\(account.id)|\(settings.isEnabled(account))|\(sourceRevision)|\(store.loginRevision(for: account))|\(read)"
    }

    private func isCurrent(_ readID: UUID, _ requestKey: String) -> Bool {
        !Task.isCancelled && historyReadID == readID && key == requestKey
    }

    func load() async {
        guard !Task.isCancelled else { return }
        let readID = UUID()
        historyReadID = readID
        loadingHistory = nil
        guard case .account(let account) = navigation.pane else { return }
        let provider = account.provider
        guard settings.isEnabled(account), provider.providesHistory else {
            ledgers[provider] = .empty
            codexAccount = nil
            return
        }

        let requestKey = key
        loadingHistory = provider
        defer { if historyReadID == readID { loadingHistory = nil } }

        let scanned = await UsageLedgerReader.shared.ledger(for: provider, refresh: true)
        guard isCurrent(readID, requestKey) else { return }
        ledgers[provider] = scanned

        if provider == .codex {
            let accountUsage = await store.codexAccountUsage()
            guard isCurrent(readID, requestKey) else { return }
            codexAccount = accountUsage
        }
    }
}
