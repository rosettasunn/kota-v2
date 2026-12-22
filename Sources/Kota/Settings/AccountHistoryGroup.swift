// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

struct AccountHistoryGroup: View {
    let account: AccountKey
    let history: AccountHistoryModel
    let settings: AppSettings
    let openTokenSpend: () -> Void

    @ViewBuilder
    var body: some View {
        if let ledger = history.ledgers[account.provider], !ledger.days.isEmpty {
            AccountUsageCard(
                provider: account.provider,
                ledger: ledger,
                credits: account.provider == .codex ? history.codexAccount : nil,
                isReading: history.loadingHistory == account.provider
            )
        } else {
            SettingsGroup(String.localized("Usage history")) {
                SettingsRow(
                    history.loadingHistory == account.provider
                        ? String.localized("Reading logs")
                        : String.localized("No history yet"),
                    subtitle: history.loadingHistory == account.provider
                        ? nil
                        : String.localized("Nothing has been logged on this Mac yet, so there is no history to add up.")
                ) {
                    if history.loadingHistory == account.provider {
                        ProgressView().controlSize(.small)
                    }
                }
            }
        }
    }
}
