// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

struct SettingsView: View {
    let store: UsageStore
    let settings: AppSettings
    @Bindable var navigation: SettingsNavigation

    @State private var spend: SpendPaneModel
    @State private var history: AccountHistoryModel
    @State private var flows: AccountFlows

    init(
        store: UsageStore,
        settings: AppSettings,
        navigation: SettingsNavigation
    ) {
        self.store = store
        self.settings = settings
        self.navigation = navigation

        let history = AccountHistoryModel(store: store, settings: settings, navigation: navigation)
        _history = State(initialValue: history)
        _spend = State(initialValue: SpendPaneModel(settings: settings, navigation: navigation))
        _flows = State(initialValue: AccountFlows(
            store: store, settings: settings, navigation: navigation, history: history
        ))
    }

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(settings: settings, navigation: navigation)
                .frame(width: 212)

            Rectangle()
                .fill(PulseTheme.Color.divider)
                .frame(width: 1)

            VStack(spacing: 0) {
                paneHeader

                Rectangle()
                    .fill(PulseTheme.Color.divider)
                    .frame(height: 1)

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            Color.clear.frame(height: 0).id("heading")

                            switch navigation.pane {
                            case .general:
                                GeneralPane(settings: settings, store: store)
                            case .spend:
                                TokenSpendPane(settings: settings, model: spend, scroll: proxy)
                            case .account(let account):
                                AccountPane(
                                    account: account, store: store, settings: settings,
                                    navigation: navigation, history: history, flows: flows,
                                    requestSpendRescan: { spend.spendRescan += 1 }, scroll: proxy
                                )
                            }
                        }
                        .frame(maxWidth: 660, alignment: .leading)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 20)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .id(settings.moneyIdentity)
                    }
                    .task(id: history.key) { await history.load() }
                    .task(id: spend.loadKey) { await spend.load() }
                    .task(id: spend.summaryRequest) { await spend.recompute() }
                    .onChange(of: navigation.pane) { _, _ in
                        proxy.scrollTo("heading", anchor: .top)
                    }
                    .onChange(of: navigation.requestID) { _, _ in
                        proxy.scrollTo("heading", anchor: .top)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(NativeVisualEffect(material: .popover, blendingMode: .behindWindow, state: .active))
        .foregroundStyle(PulseTheme.Color.text)
        .preferredColorScheme(settings.appearance.colorScheme)
        .id(settings.language)
        .frame(minWidth: 720, minHeight: 480)
    }

    private var paneHeader: some View {
        HStack(spacing: 10) {
            PulseIconContainer(size: 26) {
                switch navigation.pane {
                case .account(let account):
                    LobeIconView(account: account, size: 14)
                        .foregroundStyle(PulseTheme.Color.text)
                default:
                    PulseIcon(symbol: navigation.pane.symbol, size: 14, color: PulseTheme.Color.text)
                }
            }

            Text(verbatim: navigation.pane.title(in: settings))
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(PulseTheme.Color.text)
                .lineLimit(1)

            Spacer(minLength: 8)

            if case .account(let account) = navigation.pane {
                let enabled = settings.isEnabled(account)
                StatusPill(
                    text: enabled ? String.localized("Enabled") : String.localized("Off"),
                    tone: enabled ? .healthy : .neutral,
                    dot: true
                )
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }
}
