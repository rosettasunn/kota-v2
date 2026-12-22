// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

/// Compact account settings pane: enable toggle, connection, live usage, diagnostics, and local history.
struct AccountPane: View {
    let account: AccountKey
    let store: UsageStore
    let settings: AppSettings
    let navigation: SettingsNavigation
    let history: AccountHistoryModel
    let flows: AccountFlows
    let requestSpendRescan: @MainActor () -> Void
    let scroll: ScrollViewProxy

    private var provider: Provider { account.provider }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if !settings.isEnabled(account) {
                Text(provider.monitoringAccessDescription)
                    .foregroundStyle(PulseTheme.Color.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            SettingsGroup {
                SettingsRow(String.localized("Monitor this service")) {
                    Toggle("", isOn: Binding(
                        get: { settings.isEnabled(account) },
                        set: { settings.setEnabled($0, for: account) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                }
            }

            if !settings.needsProviderSelection {
                AccountConnectionGroup(
                    account: account, store: store, settings: settings,
                    signIn: flows.signIn, repairs: flows.repairs
                )
                .id("connection")

                ConnectionDiagnosticsView(
                    account: account, store: store, settings: settings,
                    isSigningIn: flows.signIn.isBusy,
                    repairMessage: flows.repairs.messages[account.id],
                    repair: { flows.repairs.repair($0, for: account) }
                )
                .id(account)

                AccountLiveUsageGroup(account: account, store: store, settings: settings)
            }

            if provider.providesHistory {
                AccountHistoryGroup(
                    account: account, history: history, settings: settings,
                    openTokenSpend: { navigation.open(.spend) }
                )
            }

            if provider == .antigravity, settings.readsTokenSpend {
                SettingsGroup {
                    AntigravityFolderRows {
                        history.sourceRevision += 1
                        requestSpendRescan()
                    }
                }
            }
        }
        .onChange(of: "\(account.id)|\(settings.isEnabled(account))", initial: true) { _, _ in
            flows.seed(for: account)
        }
    }
}
