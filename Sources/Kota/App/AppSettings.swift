// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import Foundation
import Observation

/// App-wide appearance preference: follow macOS system, force Light, or force Dark.
enum AppAppearance: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: .localized("System")
        case .light: .localized("Light")
        case .dark: .localized("Dark")
        }
    }

    var next: AppAppearance {
        switch self {
        case .system: .light
        case .light: .dark
        case .dark: .system
        }
    }

    @MainActor var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

/// Compact, user-facing preferences persisted in `UserDefaults`.
@Observable
final class AppSettings {
    @ObservationIgnored let defaults: UserDefaults

    enum UsageChange: Equatable {
        case schedule
        case selection
        case accounts(Set<AccountKey>)
        case all

        static func provider(_ provider: Provider) -> Self { .accounts([AccountKey(provider)]) }

        static func changedKeys<Value: Equatable>(_ old: [String: Value], _ new: [String: Value]) -> Self {
            let changed = Set(old.keys).union(new.keys).filter { old[$0] != new[$0] }
            return .accounts(Set(changed.compactMap(AccountKey.init(id:))))
        }
    }

    enum Key {
        static let showsDockIconInSettings = "settings.showsDockIconInSettings"
        static let showsUsageInMenuBar = "settings.showsUsageInMenuBar"
        static let menuBarAccount = "settings.menuBarAccount"
        static let menuBarStyle = "settings.menuBarStyle"
        static let language = "settings.language"
        static let appearance = "settings.appearance"
        static let displayCurrency = "settings.displayCurrency"
        static let manualExchangeRates = "settings.manualExchangeRates"
        static let showsRemaining = "settings.showsRemaining"
        static let usageBarStyle = "settings.usageBarStyle"
        static let refreshInterval = "settings.refreshInterval.v2"
        static let sources = "settings.sources"
        static let showsCodexResetCredits = "settings.showsCodexResetCredits"
        static let copilotShowsAmounts = "settings.copilotShowsAmounts"
        static let enabledProviders = ProviderSelection.enabledKey
        static let spendSpan = "settings.spendSpan"
        static let spendCustomDays = "settings.spendCustomDays"
        static let spendActivityView = "settings.spendActivityView"
        static let readsTokenSpend = "settings.readsTokenSpend"
    }

    static let defaultWarningThreshold: Double = 0.8

    var onChange: ((UsageChange) -> Void)?
    var onMenuBarIconChange: (() -> Void)?
    var onDockIconChange: (() -> Void)?
    var onAppearanceChange: (() -> Void)?

    var showsDockIconInSettings: Bool {
        didSet {
            guard showsDockIconInSettings != oldValue else { return }
            defaults.set(showsDockIconInSettings, forKey: Key.showsDockIconInSettings)
            onDockIconChange?()
        }
    }

    var showsUsageInMenuBar: Bool {
        didSet {
            guard showsUsageInMenuBar != oldValue else { return }
            defaults.set(showsUsageInMenuBar, forKey: Key.showsUsageInMenuBar)
            onMenuBarIconChange?()
        }
    }

    var menuBarAccount: String? {
        didSet {
            guard menuBarAccount != oldValue else { return }
            defaults.set(menuBarAccount, forKey: Key.menuBarAccount)
            onMenuBarIconChange?()
        }
    }

    var menuBarStyle: MenuBarStyle {
        didSet {
            guard menuBarStyle != oldValue else { return }
            defaults.set(menuBarStyle.rawValue, forKey: Key.menuBarStyle)
            onMenuBarIconChange?()
        }
    }

    var language: AppLanguage {
        didSet {
            guard language != oldValue else { return }
            LocalizationSource.use(language)
            defaults.set(language.rawValue, forKey: Key.language)
            onChange?(.all)
            onMenuBarIconChange?()
        }
    }

    var appearance: AppAppearance {
        didSet {
            guard appearance != oldValue else { return }
            defaults.set(appearance.rawValue, forKey: Key.appearance)
            onAppearanceChange?()
        }
    }

    var displayCurrency: DisplayCurrency = .default {
        didSet {
            guard displayCurrency != oldValue else { return }
            defaults.set(displayCurrency.rawValue, forKey: Key.displayCurrency)
            if drivesGlobalState { applyMoney() }
        }
    }

    var manualExchangeRates: [String: Double] = [:] {
        didSet {
            guard manualExchangeRates != oldValue else { return }
            defaults.set(manualExchangeRates, forKey: Key.manualExchangeRates)
            if drivesGlobalState { applyMoney() }
        }
    }

    var exchangeRates: ExchangeRates.Stored? {
        didSet {
            guard exchangeRates != oldValue else { return }
            if drivesGlobalState { applyMoney() }
        }
    }

    var showsRemaining: Bool {
        didSet {
            guard showsRemaining != oldValue else { return }
            defaults.set(showsRemaining, forKey: Key.showsRemaining)
            onMenuBarIconChange?()
        }
    }

    var usageBarStyle: UsageBarStyle {
        didSet {
            guard usageBarStyle != oldValue else { return }
            defaults.set(usageBarStyle.rawValue, forKey: Key.usageBarStyle)
        }
    }

    var refreshInterval: RefreshInterval {
        didSet {
            guard refreshInterval != oldValue else { return }
            defaults.set(refreshInterval.rawValue, forKey: Key.refreshInterval)
            onChange?(.schedule)
        }
    }

    var sources: [String: UsageSource] {
        didSet {
            guard sources != oldValue else { return }
            defaults.set(sources.mapValues(\.rawValue), forKey: Key.sources)
            onChange?(.changedKeys(oldValue, sources))
        }
    }

    var showsCodexResetCredits: Bool {
        didSet {
            guard showsCodexResetCredits != oldValue else { return }
            defaults.set(showsCodexResetCredits, forKey: Key.showsCodexResetCredits)
        }
    }

    var copilotShowsAmounts: Bool {
        didSet {
            guard copilotShowsAmounts != oldValue else { return }
            defaults.set(copilotShowsAmounts, forKey: Key.copilotShowsAmounts)
        }
    }

    var enabledAccounts: Set<String> {
        didSet {
            guard enabledAccounts != oldValue else { return }
            defaults.set(Array(enabledAccounts).sorted(), forKey: Key.enabledProviders)
            onChange?(.selection)
            onMenuBarIconChange?()
        }
    }

    var suggestedProviders: Set<Provider> = []
    @ObservationIgnored var detectedProviders: Set<Provider> = []

    // Token spend preferences
    var spendSpan: SpendSpan {
        didSet {
            guard spendSpan != oldValue else { return }
            Self.storeSpendSpan(spendSpan, in: defaults)
            if spendSpan == .custom, Self.storedSpendCustomDays(in: defaults) == nil {
                spendCustomDays = Self.defaultSpendCustomDays()
            }
        }
    }

    var spendCustomDays: ClosedRange<Date> {
        didSet {
            guard spendCustomDays != oldValue else { return }
            Self.storeSpendCustomDays(spendCustomDays, in: defaults)
        }
    }

    var spendActivityView: ActivityView {
        didSet {
            guard spendActivityView != oldValue else { return }
            Self.storeSpendActivityView(spendActivityView, in: defaults)
        }
    }

    var readsTokenSpend: Bool {
        didSet {
            guard readsTokenSpend != oldValue else { return }
            Self.storeReadsTokenSpend(readsTokenSpend, in: defaults)
        }
    }

    @ObservationIgnored private var drivesGlobalState = false

    init(
        defaults: UserDefaults = .standard,
        showsDockIconInSettings: Bool = true,
        showsUsageInMenuBar: Bool = false,
        menuBarAccount: String? = nil,
        menuBarStyle: MenuBarStyle = .figure,
        language: AppLanguage = .system,
        appearance: AppAppearance = .system,
        showsRemaining: Bool = false,
        usageBarStyle: UsageBarStyle = .default,
        refreshInterval: RefreshInterval = .default,
        sources: [String: UsageSource] = [:],
        showsCodexResetCredits: Bool = true,
        copilotShowsAmounts: Bool = true,
        enabledAccounts: Set<String> = Set(Provider.builtIn.map(\.rawValue)),
        suggestedProviders: Set<Provider> = [],
        spendSpan: SpendSpan = .default,
        spendCustomDays: ClosedRange<Date>? = nil,
        spendActivityView: ActivityView = .default,
        readsTokenSpend: Bool = true
    ) {
        self.defaults = defaults
        self.showsDockIconInSettings = showsDockIconInSettings
        self.showsUsageInMenuBar = showsUsageInMenuBar
        self.menuBarAccount = menuBarAccount
        self.menuBarStyle = menuBarStyle
        self.language = language
        self.appearance = appearance
        self.showsRemaining = showsRemaining
        self.usageBarStyle = usageBarStyle
        self.refreshInterval = refreshInterval
        self.sources = sources
        self.showsCodexResetCredits = showsCodexResetCredits
        self.copilotShowsAmounts = copilotShowsAmounts
        self.enabledAccounts = enabledAccounts
        self.suggestedProviders = suggestedProviders
        self.spendSpan = spendSpan
        self.spendCustomDays = spendCustomDays ?? Self.defaultSpendCustomDays()
        self.spendActivityView = spendActivityView
        self.readsTokenSpend = readsTokenSpend
    }

    static func restored(
        from defaults: UserDefaults = .standard,
        detected: Set<Provider> = Provider.installedOnThisMac()
    ) -> AppSettings {
        let knownAccounts = Set(Provider.builtIn.map(\.rawValue))
        let selection = ProviderSelection.restore(in: defaults, knownAccounts: knownAccounts, detected: detected)

        let rawSources = defaults.dictionary(forKey: Key.sources) as? [String: String] ?? [:]
        var restoredSources: [String: UsageSource] = [:]
        for (id, raw) in rawSources {
            if let source = UsageSource(rawValue: raw) { restoredSources[id] = source }
        }

        let language = defaults.string(forKey: Key.language).flatMap(AppLanguage.init(rawValue:)) ?? .system
        let appearance = defaults.string(forKey: Key.appearance).flatMap(AppAppearance.init(rawValue:)) ?? .system
        let interval = defaults.object(forKey: Key.refreshInterval) != nil
            ? (RefreshInterval(rawValue: defaults.integer(forKey: Key.refreshInterval)) ?? .default)
            : .default
        let barStyle = defaults.string(forKey: Key.usageBarStyle).flatMap(UsageBarStyle.init(rawValue:)) ?? .default
        let menuBarStyle = defaults.string(forKey: Key.menuBarStyle).flatMap(MenuBarStyle.init(rawValue:)) ?? .figure

        let settings = AppSettings(
            defaults: defaults,
            showsDockIconInSettings: defaults.object(forKey: Key.showsDockIconInSettings) as? Bool ?? true,
            showsUsageInMenuBar: defaults.object(forKey: Key.showsUsageInMenuBar) as? Bool ?? false,
            menuBarAccount: defaults.string(forKey: Key.menuBarAccount),
            menuBarStyle: menuBarStyle,
            language: language,
            appearance: appearance,
            showsRemaining: defaults.bool(forKey: Key.showsRemaining),
            usageBarStyle: barStyle,
            refreshInterval: interval,
            sources: restoredSources,
            showsCodexResetCredits: defaults.object(forKey: Key.showsCodexResetCredits) as? Bool ?? true,
            copilotShowsAmounts: defaults.object(forKey: Key.copilotShowsAmounts) as? Bool ?? true,
            enabledAccounts: selection.enabledAccounts,
            suggestedProviders: selection.suggestedProviders,
            spendSpan: storedSpendSpan(in: defaults),
            spendCustomDays: storedSpendCustomDays(in: defaults),
            spendActivityView: storedSpendActivityView(in: defaults),
            readsTokenSpend: storedReadsTokenSpend(in: defaults)
        )
        settings.displayCurrency = defaults.string(forKey: Key.displayCurrency)
            .flatMap(DisplayCurrency.init(rawValue:)) ?? .default
        settings.manualExchangeRates = (defaults.dictionary(forKey: Key.manualExchangeRates) as? [String: Double] ?? [:])
            .filter { $0.value.isFinite && $0.value > 0 }
        settings.detectedProviders = detected
        settings.drivesGlobalState = true
        settings.applyLanguage()
        settings.applyMoney()
        return settings
    }

    // MARK: - Accounts

    var allAccounts: [AccountKey] {
        Provider.builtIn.map { AccountKey($0) }
    }

    var orderedAccounts: [AccountKey] { allAccounts }

    var shownAccounts: [AccountKey] {
        allAccounts.filter { enabledAccounts.contains($0.id) }
    }

    var needsProviderSelection: Bool { enabledAccounts.isEmpty }

    func isEnabled(_ account: AccountKey) -> Bool {
        enabledAccounts.contains(account.id)
    }

    func setEnabled(_ enabled: Bool, for account: AccountKey) {
        if enabled {
            enabledAccounts.insert(account.id)
        } else {
            // Keep at least one enabled account once monitoring has started.
            guard enabledAccounts.count > 1 || !enabledAccounts.contains(account.id) else { return }
            enabledAccounts.remove(account.id)
        }
    }

    func applyProviderSelection(_ chosen: Set<Provider>, adding: Bool) {
        suggestedProviders.removeAll()
        let ids = Set(chosen.map(\.rawValue))
        enabledAccounts = adding ? enabledAccounts.union(ids) : ids
    }

    func dismissSuggestedProviders() {
        suggestedProviders.removeAll()
    }

    func label(for account: AccountKey) -> String {
        account.provider.displayName
    }

    func source(for account: AccountKey) -> UsageSource {
        let valid = UsageSource.options(for: account)
        if let chosen = sources[account.id], valid.contains(chosen) { return chosen }
        return .automatic
    }

    func setSource(_ source: UsageSource, for account: AccountKey) {
        var updated = sources
        updated[account.id] = source
        sources = updated
    }

    func showsAmounts(for provider: Provider) -> Bool {
        provider == .copilot ? copilotShowsAmounts : false
    }

    // MARK: - Global formatters

    func applyLanguage() {
        LocalizationSource.use(language)
    }

    func applyMoney() {
        Money.use(displayCurrency, manualRates: manualExchangeRates)
        Money.useRates(exchangeRates?.rates ?? [:])
    }

    var moneyIdentity: String {
        let code = displayCurrency.code
        return "\(code)-\(manualExchangeRates[code] ?? 0)-\(exchangeRates?.rates[code] ?? 0)"
    }

    func setManualExchangeRate(_ rate: Double?, for currency: DisplayCurrency) {
        guard currency != .usd else { return }
        if let rate, rate.isFinite, rate > 0 {
            manualExchangeRates[currency.code] = rate
        } else {
            manualExchangeRates[currency.code] = nil
        }
    }

    // MARK: - Token Spend persistence helpers

    static func storedSpendSpan(in defaults: UserDefaults) -> SpendSpan {
        defaults.string(forKey: Key.spendSpan).flatMap(SpendSpan.init(rawValue:)) ?? .default
    }

    static func storeSpendSpan(_ span: SpendSpan, in defaults: UserDefaults) {
        defaults.set(span.rawValue, forKey: Key.spendSpan)
    }

    static func defaultSpendCustomDays(now: Date = Date(), calendar: Calendar = .current) -> ClosedRange<Date> {
        let today = calendar.startOfDay(for: now)
        return (calendar.date(byAdding: .day, value: -6, to: today) ?? today)...today
    }

    static func storedSpendCustomDays(in defaults: UserDefaults) -> ClosedRange<Date>? {
        guard let stored = defaults.array(forKey: Key.spendCustomDays) as? [Double], stored.count == 2,
              stored.allSatisfy(\.isFinite), stored[0] <= stored[1]
        else { return nil }
        return Date(timeIntervalSince1970: stored[0])...Date(timeIntervalSince1970: stored[1])
    }

    static func storeSpendCustomDays(_ days: ClosedRange<Date>, in defaults: UserDefaults) {
        defaults.set([days.lowerBound.timeIntervalSince1970, days.upperBound.timeIntervalSince1970],
                     forKey: Key.spendCustomDays)
    }

    static func storedSpendActivityView(in defaults: UserDefaults) -> ActivityView {
        defaults.string(forKey: Key.spendActivityView).flatMap(ActivityView.init(rawValue:)) ?? .default
    }

    static func storeSpendActivityView(_ view: ActivityView, in defaults: UserDefaults) {
        defaults.set(view.rawValue, forKey: Key.spendActivityView)
    }

    static func storedReadsTokenSpend(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: Key.readsTokenSpend) as? Bool ?? true
    }

    static func storeReadsTokenSpend(_ enabled: Bool, in defaults: UserDefaults) {
        defaults.set(enabled, forKey: Key.readsTokenSpend)
    }
}
