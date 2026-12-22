// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

struct SettingsSidebar: View {
    let settings: AppSettings
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                section(String.localized("Application")) {
                    row(.general)
                    row(.spend)
                }

                let enabled = settings.orderedAccounts.filter(settings.isEnabled)
                if !enabled.isEmpty {
                    section(String.localized("Enabled")) {
                        ForEach(enabled) { account in
                            row(.account(account), dotColor: PulseTheme.Brand.color(for: account.provider))
                        }
                    }
                }

                let disabled = settings.orderedAccounts.filter { !settings.isEnabled($0) }
                if !disabled.isEmpty {
                    section(String.localized("Subscriptions")) {
                        ForEach(disabled) { account in
                            row(.account(account))
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 14)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            PulseSectionHeader(title: title)
                .padding(.horizontal, 9)
                .padding(.bottom, 2)
            content()
        }
    }

    private func row(_ pane: SettingsPane, dotColor: Color? = nil) -> some View {
        NativeSidebarRow(
            title: pane.title(in: settings),
            isSelected: navigation.pane == pane,
            dotColor: dotColor,
            action: {
                withAnimation(PulseTheme.Motion.quick) {
                    navigation.pane = pane
                }
            }
        ) {
            switch pane {
            case .account(let account):
                LobeIconView(account: account, size: 14)
            default:
                PulseIcon(symbol: pane.symbol, size: 15)
            }
        }
    }
}

private struct NativeSidebarRow<Icon: View>: View {
    let title: String
    let isSelected: Bool
    let dotColor: Color?
    let action: () -> Void
    @ViewBuilder let icon: Icon

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                icon
                    .foregroundStyle(isSelected ? PulseTheme.Color.text : PulseTheme.Color.muted)
                    .frame(width: 18, height: 18)

                Text(verbatim: title)
                    .font(isSelected ? PulseTheme.Font.rowTitle : PulseTheme.Font.row)
                    .foregroundStyle(isSelected ? PulseTheme.Color.text : PulseTheme.Color.muted)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let dotColor {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6.5)
            .background {
                RoundedRectangle(cornerRadius: PulseTheme.Radius.sm, style: .continuous)
                    .fill(
                        isSelected
                            ? PulseTheme.Color.surfaceHover
                            : (hovered ? PulseTheme.Color.surfaceHover.opacity(0.6) : Color.clear)
                    )
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(PulseTheme.Motion.quick, value: hovered)
    }
}
