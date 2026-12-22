// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

struct ProviderSetupView: View {
    let settings: AppSettings
    let providers: [Provider]
    let isInitial: Bool
    let finish: (Set<Provider>) -> Void
    let dismiss: () -> Void
    @State private var selected: Set<Provider> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(PulseTheme.Color.text)
                Text(explanation)
                    .font(.system(size: 12.5))
                    .foregroundStyle(PulseTheme.Color.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Grouped the way Settings lists them. Each group keeps the
                    // order it was handed: detected first, then by name.
                    ForEach(Provider.Billing.allCases, id: \.self) { billing in
                        let group = providers.filter { $0.billing == billing }
                        if !group.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                PulseSectionHeader(title: billing.sectionTitle)
                                    .padding(.leading, 4)
                                VStack(spacing: 0) {
                                    ForEach(Array(group.enumerated()), id: \.element.id) { index, provider in
                                        if index > 0 { SettingsRowDivider() }
                                        ProviderSetupRow(
                                            provider: provider,
                                            detected: settings.detectedProviders.contains(provider),
                                            isSelected: Binding(
                                                get: { selected.contains(provider) },
                                                set: { enabled in
                                                    if enabled { selected.insert(provider) }
                                                    else { selected.remove(provider) }
                                                }
                                            )
                                        )
                                    }
                                }
                                .pulseCard()
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }

            Rectangle().fill(PulseTheme.Color.divider).frame(height: 1)

            HStack {
                Button(String.localized("Select detected services")) {
                    selected.formUnion(Set(providers).intersection(settings.detectedProviders))
                }
                .buttonStyle(PulseButtonStyle())
                .disabled(Set(providers).isDisjoint(with: settings.detectedProviders))
                Spacer()
                Button(String.localized("Not now"), action: dismiss)
                    .buttonStyle(PulseButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(String.localized("Done")) { finish(selected) }
                    .buttonStyle(PulseButtonStyle(variant: .primary))
                    .keyboardShortcut(.defaultAction)
                    .disabled(isInitial && selected.isEmpty)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)
        }
        .background(NativeVisualEffect(material: .popover, blendingMode: .behindWindow, state: .active))
        .preferredColorScheme(settings.appearance.colorScheme)
        .frame(minWidth: 620, minHeight: 480)
        .id(settings.language)
    }

    private var title: String {
        isInitial ? .localized("Choose services to monitor") : .localized("New services detected")
    }

    private var explanation: String {
        isInitial
            ? .localized("Choose at least one service. Pulse reads logins and usage only after you finish; you can change this later in Settings.")
            : .localized("This version supports more services found on your Mac. Choose any to add; your current choices stay.")
    }
}

private struct ProviderSetupRow: View {
    let provider: Provider
    let detected: Bool
    @Binding var isSelected: Bool

    var body: some View {
        Toggle(isOn: $isSelected) {
            HStack(alignment: .top, spacing: 12) {
                PulseIconContainer(size: 28) {
                    LobeIconView(provider: provider, size: 16)
                        .foregroundStyle(PulseTheme.Color.text)
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(provider.displayName)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(PulseTheme.Color.text)
                        if detected {
                            StatusPill(text: String.localized("Detected on this Mac"), tone: .healthy, dot: true)
                        }
                    }
                    Text(provider.monitoringAccessDescription)
                        .font(.system(size: 11.5))
                        .foregroundStyle(PulseTheme.Color.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .toggleStyle(.checkbox)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

#Preview {
    ProviderSetupView(
        settings: AppSettings(enabledAccounts: []),
        providers: Provider.builtIn, isInitial: true,
        finish: { _ in }, dismiss: {}
    )
}
