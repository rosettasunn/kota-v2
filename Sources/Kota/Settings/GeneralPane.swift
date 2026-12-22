// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

/// Compact General settings: launch, menu bar display, refresh cadence, language, currency.
struct GeneralPane: View {
    let settings: AppSettings
    let store: UsageStore

    @State private var login = LoginItem.lastKnown

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsGroup(String.localized("Menu bar")) {
                SettingsRow(
                    String.localized("Show usage in the menu bar"),
                    subtitle: String.localized("A ring's mark and figure beside the icon, red past the warning line.")
                ) {
                    Toggle("", isOn: Binding(
                        get: { settings.showsUsageInMenuBar },
                        set: { settings.showsUsageInMenuBar = $0 }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                }

                if settings.showsUsageInMenuBar {
                    SettingsRowDivider()

                    SettingsRow(
                        String.localized("Menu bar shows"),
                        subtitle: String.localized("An account switched off falls back to the fullest ring.")
                    ) {
                        Picker("", selection: Binding(
                            get: {
                                settings.menuBarAccount.flatMap { id in
                                    settings.shownAccounts.contains { $0.id == id } ? id : nil
                                }
                            },
                            set: { settings.menuBarAccount = $0 }
                        )) {
                            Text(localized: "Fullest ring").tag(String?.none)
                            ForEach(settings.shownAccounts, id: \.id) { account in
                                Text(verbatim: settings.label(for: account)).tag(String?.some(account.id))
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: SettingsLayout.controlWidth, alignment: .trailing)
                    }

                    SettingsRowDivider()

                    SettingsRow(String.localized("Menu bar style")) {
                        Picker("", selection: Binding(
                            get: { settings.menuBarStyle },
                            set: { settings.menuBarStyle = $0 }
                        )) {
                            Text(localized: "Figure").tag(MenuBarStyle.figure)
                            Text(localized: "Ring").tag(MenuBarStyle.ring)
                            Text(localized: "Split").tag(MenuBarStyle.split)
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .fixedSize()
                    }
                }

                SettingsRowDivider()

                SettingsRow(String.localized("Show what's left")) {
                    Toggle("", isOn: Binding(
                        get: { settings.showsRemaining },
                        set: { settings.showsRemaining = $0 }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                }

                SettingsRowDivider()

                SettingsRow(String.localized("Progress bars")) {
                    Picker("", selection: Binding(
                        get: { settings.usageBarStyle },
                        set: { settings.usageBarStyle = $0 }
                    )) {
                        ForEach(UsageBarStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }
            }

            SettingsGroup(String.localized("Application")) {
                SettingsRow(
                    String.localized("Open at login"),
                    subtitle: loginSubtitle
                ) {
                    Toggle("", isOn: Binding(
                        get: { (login ?? .off) != .off },
                        set: {
                            LoginItem.setEnabled($0)
                            login = $0 ? .on : .off
                            Task { login = await LoginItem.refreshState() }
                        }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .disabled(login == nil)
                }
                .task { login = await LoginItem.refreshState() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { login = await LoginItem.refreshState() }
                }

                SettingsRowDivider()

                SettingsRow(
                    String.localized("Check every"),
                    subtitle: refreshSubtitle
                ) {
                    Picker("", selection: Binding(
                        get: { settings.refreshInterval },
                        set: { settings.refreshInterval = $0 }
                    )) {
                        ForEach(RefreshInterval.allCases) { interval in
                            Text(interval.title).tag(interval)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: SettingsLayout.controlWidth, alignment: .trailing)
                }

                SettingsRowDivider()

                SettingsRow(
                    String.localized("Appearance")
                ) {
                    Picker("", selection: Binding(
                        get: { settings.appearance },
                        set: { settings.appearance = $0 }
                    )) {
                        ForEach(AppAppearance.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: SettingsLayout.controlWidth, alignment: .trailing)
                }

                SettingsRowDivider()

                SettingsRow(
                    String.localized("Interface language"),
                    subtitle: String.localized("Takes effect right away.")
                ) {
                    Picker("", selection: Binding(
                        get: { settings.language },
                        set: { settings.language = $0 }
                    )) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.title).tag(language)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: SettingsLayout.controlWidth, alignment: .trailing)
                }

                SettingsRowDivider()

                SettingsRow(String.localized("Currency")) {
                    Picker("", selection: Binding(
                        get: { settings.displayCurrency },
                        set: { settings.displayCurrency = $0 }
                    )) {
                        ForEach(DisplayCurrency.allCases) { currency in
                            Text(currency.title).tag(currency)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: SettingsLayout.controlWidth, alignment: .trailing)
                }
            }
        }
    }

    private var refreshSubtitle: String {
        if settings.refreshInterval == .automatic {
            let minutes = max(Int((store.currentInterval / 60).rounded()), 1)
            return .localized("Now: \(String(minutes)) min")
        }
        return ""
    }

    private var loginSubtitle: String {
        switch login {
        case .needsApproval:
            .localized("Waiting for approval in System Settings › General › Login Items.")
        case .on, .off, nil:
            .localized("Start Pulse automatically when you log in.")
        }
    }
}
