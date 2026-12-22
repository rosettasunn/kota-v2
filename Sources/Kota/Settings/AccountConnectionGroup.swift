// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

struct AccountConnectionGroup: View {
    let account: AccountKey
    let store: UsageStore
    let settings: AppSettings
    @Bindable var signIn: ProviderSignInModel
    let repairs: ConnectionRepairModel

    private var provider: Provider { account.provider }

    var body: some View {
        SettingsGroup(String.localized("Connection")) {
            if provider.hasSourceChoice {
                let source = settings.source(for: account)
                SettingsRow(
                    String.localized("Read usage from"),
                    subtitle: source.detail(for: provider)
                ) {
                    Picker("", selection: Binding(
                        get: { settings.source(for: account) },
                        set: { settings.setSource($0, for: account) }
                    )) {
                        ForEach(UsageSource.options(for: account)) { option in
                            Text(option.title(for: provider)).tag(option)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: SettingsLayout.controlWidth, alignment: .trailing)
                }
            } else if let route = provider.statedRoute {
                SettingsRow(String.localized("Read usage from"), subtitle: route.note) {
                    Text(verbatim: route.name)
                        .foregroundStyle(PulseTheme.Color.muted)
                }
            }

            if provider == .claudeCode {
                SettingsRowDivider()
                ClaudeCodeStatusLineRow(store: store, repairs: repairs)
            }

            if provider == .copilot {
                SettingsRowDivider()
                copilotRow
            }
        }
    }

    @ViewBuilder
    private var copilotRow: some View {
        if let prompt = signIn.copilotPrompt {
            SettingsRow(
                String.localized("Enter code \(prompt.userCode) on GitHub"),
                subtitle: String.localized("Copied to clipboard. Waiting for GitHub…")
            ) {
                HStack(spacing: 8) {
                    Button(String.localized("Open GitHub")) {
                        NSWorkspace.shared.open(prompt.verificationURL)
                    }
                    .buttonStyle(PulseButtonStyle(variant: .primary))
                    Button(String.localized("Cancel")) {
                        signIn.cancelSignIn()
                    }
                    .buttonStyle(PulseButtonStyle())
                }
            }
        } else {
            SettingsRow(
                String.localized("GitHub account"),
                subtitle: signIn.copilotMessage
                    ?? (signIn.copilotSignedIn
                        ? String.localized("Signed in")
                        : String.localized("Sign in with GitHub to read your Copilot quota."))
            ) {
                if signIn.copilotSignedIn {
                    Button(String.localized("Sign out")) {
                        signIn.signOutCopilot()
                    }
                    .buttonStyle(PulseButtonStyle())
                } else {
                    Button(String.localized("Sign in with GitHub…")) {
                        signIn.startCopilotSignIn()
                    }
                    .buttonStyle(PulseButtonStyle(variant: .primary))
                }
            }
        }
    }
}
