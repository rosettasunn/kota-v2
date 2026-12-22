// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

/// Compact time-range selector in the popover header.
enum MenuSpendRange: String, CaseIterable, Identifiable {
    case today, week, month

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .today: .localized("Today")
        case .week: .localized("7d")
        case .month: .localized("Month")
        }
    }

    var fullTitle: String {
        switch self {
        case .today: .localized("Today")
        case .week: .localized("Last 7 days")
        case .month: .localized("This month")
        }
    }

    var span: SpendSpan {
        switch self {
        case .today: .today
        case .week: .week
        case .month: .thisMonth
        }
    }
}

/// Lightweight popover state; releases its 2 KB glance snapshot when the menu closes.
@MainActor
@Observable
final class MenuDashboardModel {
    var range: MenuSpendRange = .today
    var glance: MenuSpendGlance?

    func releaseMemory() {
        glance = nil
    }
}

/// Refined, single-page 304pt menu bar popover for Kota:
/// - No model-switcher tab bar: every enabled service's 5h / 7d limits appear together on one compact page.
/// - Icon-only service column + razor-aligned short progress bars (`80pt`) + tabular percentages + compact countdowns.
/// - Compact Hero spend figure + emerald Sparkline (loaded from 2 KB `menu-glance.json`).
struct MenuDashboard: View {
    let store: UsageStore
    let settings: AppSettings
    @Bindable var model: MenuDashboardModel
    var onResize: (CGSize) -> Void = { _ in }
    var onRefresh: () -> Void = {}
    var onOpenSettings: () -> Void = {}
    var onOpenTokenSpend: () -> Void = {}
    var onOpenAccount: (AccountKey) -> Void = { _ in }

    static let width: CGFloat = 304
    static let horizontalPadding: CGFloat = 12

    @State private var hoveredPoint: SparklineView.Point?
    @State private var copied = false

    private var accounts: [AccountKey] { settings.shownAccounts }

    private var onlineCount: Int {
        accounts.count { account in
            let usage = store.usage(for: account)
            return !usage.windows.isEmpty || usage.creditBalance != nil
        }
    }

    private var appearanceSymbol: PulseSymbol {
        switch settings.appearance {
        case .system: .circleHalf
        case .light: .sunMax
        case .dark: .moon
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            topHeader

            if settings.readsTokenSpend, let glance = model.glance, !glance.days.isEmpty {
                heroSection(glance: glance)
                    .padding(.horizontal, Self.horizontalPadding)
                    .padding(.vertical, 9)
                Rectangle().fill(PulseTheme.Color.divider).frame(height: 1)
            }

            if !accounts.isEmpty {
                providersList
            } else if settings.needsProviderSelection {
                Button(String.localized("Choose services to start monitoring…"), action: onOpenSettings)
                    .buttonStyle(PulseButtonStyle())
                    .padding(Self.horizontalPadding)
            }
        }
        .frame(width: Self.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(PulseTheme.Color.text)
        .preferredColorScheme(settings.appearance.colorScheme)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { onResize($0) }
        .onAppear {
            if settings.readsTokenSpend, model.glance == nil {
                model.glance = MenuSpendGlance.load()
            }
        }
        .task(id: settings.readsTokenSpend) {
            guard settings.readsTokenSpend, model.glance == nil else { return }
            model.glance = await AgentLedgers.shared.ensureGlance()
        }
        .onChange(of: model.range) { _, _ in
            hoveredPoint = nil
        }
    }

    // MARK: - 1. Slim Header

    private var topHeader: some View {
        HStack(spacing: 6) {
            HStack(spacing: 5.5) {
                Circle()
                    .fill(onlineCount > 0 ? PulseTheme.Color.emeraldDot : PulseTheme.Color.subtle)
                    .frame(width: 6, height: 6)

                Text(verbatim: "Kota")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PulseTheme.Color.text)
            }

            Spacer(minLength: 4)

            if settings.readsTokenSpend, model.glance != nil {
                rangeSegmentedControl
            }

            HStack(spacing: 1) {
                PulseIconButton(
                    symbol: appearanceSymbol,
                    help: "\(String.localized("Appearance")): \(settings.appearance.title)",
                    iconSize: 11,
                    frameSize: 20,
                    action: { settings.appearance = settings.appearance.next }
                )
                if settings.readsTokenSpend {
                    PulseIconButton(
                        symbol: .chartBar,
                        help: String.localized("Token spend"),
                        iconSize: 11,
                        frameSize: 20,
                        action: onOpenTokenSpend
                    )
                }
                PulseIconButton(
                    symbol: .rotateCw,
                    help: String.localized("Refresh"),
                    iconSize: 11,
                    frameSize: 20,
                    disabled: store.isRefreshing,
                    action: onRefresh
                )
                PulseIconButton(
                    symbol: .gear,
                    help: String.localized("Settings…"),
                    iconSize: 11,
                    frameSize: 20,
                    action: onOpenSettings
                )
            }
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, 7)
        .overlay(alignment: .bottom) {
            Rectangle().fill(PulseTheme.Color.divider).frame(height: 1)
        }
    }

    private var rangeSegmentedControl: some View {
        HStack(spacing: 1) {
            ForEach(MenuSpendRange.allCases) { item in
                let isSelected = model.range == item
                Button {
                    model.range = item
                } label: {
                        Text(verbatim: item.shortTitle)
                            .font(PulseTheme.Font.micro)
                            .foregroundStyle(isSelected ? PulseTheme.Color.text : PulseTheme.Color.muted)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: PulseTheme.Radius.xs, style: .continuous)
                                        .fill(PulseTheme.Color.segActive)
                                }
                            }
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2)
            .background(
                PulseTheme.Color.segBg,
                in: RoundedRectangle(cornerRadius: PulseTheme.Radius.sm, style: .continuous)
            )
    }

    // MARK: - 2. Compact Hero Spend + Sparkline

    private func heroSection(glance: MenuSpendGlance) -> some View {
        let totals = glance.rangeTotals(for: model.range)
        let sparkPoints = Self.sparklinePoints(days: totals.days, todayHours: glance.todayHours, range: model.range)
        let activeLabel = hoveredPoint?.label ?? model.range.fullTitle
        let noPriceAtAll = totals.tokens > 0 && totals.unpriced == totals.tokens
        let heroText: String = {
            if let hoveredPoint { return hoveredPoint.formattedValue }
            if noPriceAtAll { return TokenCount.short(totals.tokens) }
            return SpendFormat.money(totals.cost)
        }()

        return HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: activeLabel)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(PulseTheme.Color.muted)
                    .lineLimit(1)

                Button {
                    copyHeroSummary(tokens: totals.tokens, cost: totals.cost, unpriced: totals.unpriced)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(verbatim: heroText)
                            .font(PulseTheme.Font.hero)
                            .monospacedDigit()
                            .tracking(-0.4)
                            .contentTransition(.numericText())
                            .animation(PulseTheme.Motion.easeOut, value: heroText)
                            .foregroundStyle(PulseTheme.Color.text)

                        Text(verbatim: copied
                             ? String.localized("Copied")
                             : (hoveredPoint?.secondaryText ?? String.localized("\(TokenCount.short(totals.tokens)) tokens")))
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(copied ? PulseTheme.Color.emeraldText : PulseTheme.Color.muted)
                            .lineLimit(1)
                    }
                }
                .buttonStyle(.plain)
                .help(String.localized("Copy"))
            }

            Spacer(minLength: 4)

            if sparkPoints.count >= 2 {
                SparklineView(points: sparkPoints) { pt in
                    hoveredPoint = pt
                }
                .frame(width: 88, height: 28)
            }
        }
    }

    // MARK: - 3. All Providers' 5h / 7d Limits on One Page

    private var providersList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(accounts.enumerated()), id: \.element.id) { index, account in
                if index > 0 {
                    Rectangle()
                        .fill(PulseTheme.Color.divider)
                        .frame(height: 1)
                        .padding(.horizontal, Self.horizontalPadding)
                }
                CompactProviderBlock(
                    account: account,
                    usage: store.usage(for: account),
                    settings: settings,
                    onOpen: { onOpenAccount(account) }
                )
            }
        }
        .padding(.vertical, 3)
    }

    // MARK: - Helpers

    private func copyHeroSummary(tokens: Int, cost: Double, unpriced: Int) {
        let money = (tokens > 0 && unpriced == tokens) ? "—" : SpendFormat.money(cost)
        let text = "[Kota] \(model.range.fullTitle): \(money) (\(TokenCount.short(tokens)) tokens)"
        NSPasteboard.general.clearContents()
        _ = NSPasteboard.general.setString(text, forType: .string)
        copied = true
        Task {
            try? await Task.sleep(for: .milliseconds(1400))
            copied = false
        }
    }

    static func sparklinePoints(
        days: [MenuSpendGlance.Day],
        todayHours: [Int: Int],
        range: MenuSpendRange
    ) -> [SparklineView.Point] {
        if range == .today, !todayHours.isEmpty {
            let currentHour = Calendar.current.component(.hour, from: Date())
            let endHour = max(currentHour, todayHours.keys.max() ?? currentHour)
            return (0...endHour).map { hour in
                let tokens = todayHours[hour] ?? 0
                return SparklineView.Point(
                    id: "h-\(hour)",
                    label: SpendFormat.hour(hour),
                    value: Double(tokens),
                    formattedValue: TokenCount.short(tokens),
                    secondaryText: String.localized("\(TokenCount.short(tokens)) tokens")
                )
            }
        }
        let formatter = DateFormatter()
        formatter.locale = LocalizationSource.locale
        formatter.setLocalizedDateFormatFromTemplate("Md")

        return days.map { day in
            let hasPrice = !(day.tokens > 0 && day.unpricedTokens == day.tokens)
            let metric = hasPrice ? day.cost : Double(day.tokens)
            let formatted = hasPrice ? SpendFormat.money(day.cost) : TokenCount.short(day.tokens)
            return SparklineView.Point(
                id: "d-\(day.date.timeIntervalSince1970)",
                label: formatter.string(from: day.date),
                value: metric,
                formattedValue: formatted,
                secondaryText: String.localized("\(TokenCount.short(day.tokens)) tokens")
            )
        }
    }
}

/// One compact provider block: icon-only left column + all 5h/7d limit rows aligned right beside it.
private struct CompactProviderBlock: View {
    let account: AccountKey
    let usage: ProviderUsage
    let settings: AppSettings
    let onOpen: () -> Void

    @State private var hovered = false

    private var labelColumnWidth: CGFloat { 64 }
    private var barWidth: CGFloat { 80 }
    private var percentWidth: CGFloat { 32 }

    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .top, spacing: 8) {
                LobeIconView(account: account, size: 13)
                    .foregroundStyle(hovered ? PulseTheme.Color.text : PulseTheme.Color.textSecondary)
                    .frame(width: 16, height: 15, alignment: .center)
                    .help(settings.label(for: account))

                VStack(alignment: .leading, spacing: 4.5) {
                    if !usage.windows.isEmpty {
                        ForEach(usage.windows) { window in
                            limitLine(window)
                        }
                    } else if let balance = usage.creditBalance {
                        HStack(spacing: 6) {
                            Text(verbatim: settings.label(for: account))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(PulseTheme.Color.muted)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(verbatim: balance)
                                .font(.system(size: 11, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(PulseTheme.Color.text)
                        }
                    } else {
                        HStack(spacing: 6) {
                            Text(verbatim: settings.label(for: account))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(PulseTheme.Color.muted)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(localized: "No reading")
                                .font(.system(size: 10))
                                .foregroundStyle(PulseTheme.Color.subtle)
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, MenuDashboard.horizontalPadding)
            .padding(.vertical, 7)
            .background(hovered ? PulseTheme.Color.surfaceHover.opacity(0.6) : Color.clear)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help(settings.label(for: account))
    }

    private func limitLine(_ window: UsageWindow) -> some View {
        let remaining = settings.showsRemaining
        let spent = UsageTint.isSpent(window)
        let warningAt = AppSettings.defaultWarningThreshold
        let percent = window.percentText(remaining: remaining)
        let fraction = remaining && !spent ? window.remainingFraction : window.usedFraction
        let pctColor: Color = {
            if spent || window.usedFraction >= warningAt { return PulseTheme.Color.roseText }
            if window.usedFraction >= UsageTint.cautionThreshold { return PulseTheme.Color.amberText }
            return PulseTheme.Color.text
        }()

        return HStack(alignment: .center, spacing: 6) {
            Text(verbatim: Self.shortWindowLabel(window))
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(PulseTheme.Color.muted)
                .lineLimit(1)
                .frame(width: labelColumnWidth, alignment: .leading)

            UsageBar(
                fraction: fraction,
                accent: window.tint(warningAt: warningAt),
                track: PulseTheme.Color.track,
                style: settings.usageBarStyle
            )
            .frame(width: barWidth, height: settings.usageBarStyle == .segmented ? UsageBar.compactSegmentedHeight : UsageBar.compactContinuousHeight)

            Text(verbatim: percent)
                .font(.system(size: 10.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(pctColor)
                .frame(width: percentWidth, alignment: .trailing)

            Spacer(minLength: 2)

            if let reset = Self.compactReset(window) {
                Text(verbatim: reset)
                    .font(.system(size: 9.5))
                    .monospacedDigit()
                    .foregroundStyle(PulseTheme.Color.subtle)
                    .lineLimit(1)
            }
        }
        .frame(height: 15)
        .help("\(settings.label(for: account)) · \(window.name) · \(UsageDetailCard.resetDescription(window))")
    }

    /// Ultra-compact window tag (`5h`, `7d`, `Gemini 5h`, `3P 7d`, etc.).
    private static func shortWindowLabel(_ window: UsageWindow) -> String {
        let period: String = switch window.kind {
        case .fiveHour: "5h"
        case .weekly: "7d"
        case .daily: "1d"
        case .monthly: "30d"
        default: window.name
        }
        guard let rawScope = window.scope, !rawScope.isEmpty else { return period }
        let shortScope: String = {
            let lower = rawScope.lowercased()
            if lower.contains("claude") && lower.contains("gpt") { return "3P" }
            if lower.contains("gemini") { return "Gemini" }
            if lower.contains("claude") { return "Claude" }
            return String(rawScope.prefix(7))
        }()
        return "\(shortScope) \(period)"
    }

    /// Compact reset countdown (`42m`, `2h 15m`, `3d 4h`) that fits cleanly in one column.
    private static func compactReset(_ window: UsageWindow) -> String? {
        guard let resets = window.resetsAt else { return nil }
        let seconds = Int(resets.timeIntervalSinceNow)
        guard seconds > 0 else { return nil }
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3600
        let minutes = (seconds % 3600) / 60
        if days > 0 {
            return hours > 0 ? "\(days)d \(hours)h" : "\(days)d"
        }
        if hours > 0 {
            return minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
        }
        return "\(max(minutes, 1))m"
    }
}
