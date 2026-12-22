// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import Foundation
import Observation

/// Holds the current usage for each monitored provider and keeps it refreshed
/// on a single adaptive one-shot timer.
@MainActor
@Observable
final class UsageStore {
    private(set) var usage: [String: ProviderUsage] = [:]
    private(set) var diagnostics: [String: ConnectionDiagnostic] = [:]
    private(set) var isRefreshing = false
    private var refreshingAccount: AccountKey?
    private(set) var currentInterval: TimeInterval = AdaptiveRefresh.floor
    private(set) var codexResetCredits: CodexResetCredits?

    private let settings: AppSettings
    private var routes: [AccountKey: UsageSource]
    private var enabled: Set<AccountKey>
    private var loginRevisions: [AccountKey: Int] = [:]
    @ObservationIgnored private var cacheClears: [AccountKey: Task<Void, Never>] = [:]
    private let appServer = CodexAppServer()
    private let services: any UsageServiceFactory
    private let cache: UsageCache
    private let clock: () -> Date
    private(set) var timer: Timer?
    private var observers: [(center: NotificationCenter, token: any NSObjectProtocol)] = []
    private var apiKeys: [Provider: String] = [:]
    private var queued: Set<AccountKey> = []
    private var queuedSettings: Set<AccountKey> = []
    private var queuedFullPass = false
    private var queuedTimer: Set<AccountKey> = []
    private var refreshStartedAt: Date?
    private var generation = 0
    private var currentPass = 0
    private var invalidatedAccounts = Set<AccountKey>()
    private var signals = AdaptiveRefresh.Signals()
    private var askedAt: [String: Date] = [:]
    private var screensAsleep = false
    private var codexResetCreditsAsk = 0

    func loginRevision(for account: AccountKey) -> Int { loginRevisions[account] ?? 0 }

    init(
        settings: AppSettings,
        services: (any UsageServiceFactory)? = nil,
        cache: UsageCache = .shared,
        clock: @escaping () -> Date = Date.init
    ) {
        self.settings = settings
        self.routes = Self.routes(in: settings)
        self.enabled = Set(settings.shownAccounts)
        self.services = services ?? LiveUsageServices(settings: settings, appServer: appServer)
        self.cache = cache
        self.clock = clock

        for account in settings.allAccounts {
            usage[account.id] = Self.initialState(for: account)
        }
    }

    private static func initialState(for account: AccountKey) -> ProviderUsage {
        guard account.provider.keepsOwnCredential else {
            return .unavailable(account, reason: .loading)
        }
        return .unavailable(account, reason: .notSignedIn)
    }

    func refreshCodexResetCredits() {
        codexResetCreditsAsk += 1
        let ask = codexResetCreditsAsk
        let codex = AccountKey(.codex)
        guard settings.showsCodexResetCredits, settings.isEnabled(codex) else {
            codexResetCredits = nil
            return
        }
        Task { [weak self] in
            guard let self, ask == self.codexResetCreditsAsk, self.settings.showsCodexResetCredits else { return }
            let reading = await self.services.codexResetCredits()
            guard ask == self.codexResetCreditsAsk, self.settings.showsCodexResetCredits else { return }
            self.codexResetCredits = reading.summary
        }
    }

    func codexAccountUsage() async -> CodexAccountUsage? {
        guard settings.isEnabled(AccountKey(.codex)) else { return nil }
        return await services.codexAccountUsage()
    }

    func loadAPIKeys(for account: AccountKey? = nil) {
        if let account {
            reloadCredential(for: account)
        } else {
            for provider in Provider.builtIn { reloadCredential(for: AccountKey(provider)) }
        }
    }

    private func reloadCredential(for account: AccountKey) {
        let provider = account.provider
        guard provider.keepsOwnCredential else { return }
        apiKeys[provider] = settings.isEnabled(account) ? services.storedKey(for: provider) : nil

        guard case .unavailable(let reason) = usage[account.id]?.state,
              [.loading, .signedOut, .notSignedIn].contains(reason)
        else { return }
        usage[account.id] = Self.initialState(for: account)
    }

    func isRefreshing(_ account: AccountKey) -> Bool {
        isRefreshing && refreshingAccount == account
    }

    func start() {
        guard !settings.needsProviderSelection, observers.isEmpty else { return }
        NetworkPath.start()
        observe()
        loadAPIKeys()

        enabled = Set(settings.shownAccounts)
        Task { [accounts = settings.shownAccounts, revisions = loginRevisions] in
            for account in accounts {
                guard let cached = await self.cache.lastReading(for: account),
                      self.settings.isEnabled(account), self.loginRevisions[account] == revisions[account],
                      self.cacheClears[account] == nil else { continue }
                guard case .unavailable = self.usage(for: account).state else { continue }
                self.usage[account.id] = cached
            }
            self.refresh()
        }

        Task { [appServer, self] in
            await appServer.setRateLimitsChangedHandler { [weak self] in
                Task { @MainActor in self?.refresh() }
            }
        }
    }

    private func interval(for provider: Provider) -> TimeInterval {
        settings.refreshInterval.seconds
            ?? AdaptiveRefresh.interval(for: signals, isWatched: provider.spendingIsWatchedLocally)
    }

    func settingsChanged(_ change: AppSettings.UsageChange = .all) {
        if settings.needsProviderSelection {
            guard change == .selection, !enabled.isEmpty else { return }
            for account in enabled { disownRequests(for: account) }
            enabled.removeAll()
            apiKeys.removeAll()
            scheduleNext()
            return
        }
        if change == .schedule {
            scheduleNext()
            return
        }

        let shown = Set(settings.shownAccounts)
        let added = shown.subtracting(enabled)
        let removed = enabled.subtracting(shown)
        for account in removed { disownRequests(for: account) }
        enabled = shown

        let now = Self.routes(in: settings)
        var moved: Set<AccountKey> = []
        for (account, route) in now {
            if let old = routes[account], old != route {
                invalidateReading(for: account)
                moved.insert(account)
            }
        }
        routes = now

        if change != .all {
            var targets = added.union(moved)
            if case .accounts(let edited) = change { targets.formUnion(edited) }
            targets.formIntersection(shown)
            for account in moved.union(added).union(removed) { reloadCredential(for: account) }
            if targets.isEmpty { scheduleNext() }
            else { refresh(dueOnly: false, restrictingTo: targets) }
            return
        }

        loadAPIKeys()
        refresh()
    }

    private static func routes(in settings: AppSettings) -> [AccountKey: UsageSource] {
        var routes: [AccountKey: UsageSource] = [:]
        for account in settings.allAccounts {
            routes[account] = settings.source(for: account)
        }
        return routes
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        observers.forEach { $0.center.removeObserver($0.token) }
        observers.removeAll()
        Task { [appServer] in await appServer.shutDown() }
    }

    func refresh(dueOnly: Bool = false) {
        refresh(dueOnly: dueOnly, restrictingTo: nil)
    }

    private func refresh(dueOnly: Bool, restrictingTo targets: Set<AccountKey>?) {
        guard !settings.needsProviderSelection else { return }
        if isRefreshing, let started = refreshStartedAt,
           clock().timeIntervalSince(started) > Self.passCeiling {
            isRefreshing = false
            generation += 1
        }

        guard !isRefreshing else {
            if let targets { queuedSettings.formUnion(targets) }
            else if dueOnly { queuedTimer = enabled }
            else { queuedFullPass = true }
            return
        }
        isRefreshing = true
        refreshStartedAt = clock()
        refreshingAccount = nil
        generation += 1
        currentPass = generation
        invalidatedAccounts.removeAll()
        let pass = generation
        let previous = usage

        let now = clock()
        let accounts = settings.shownAccounts.filter { targets?.contains($0) ?? true }
        let wanted = Self.providersToAsk(
            from: accounts,
            dueOnly: dueOnly,
            askedAt: askedAt,
            interval: { self.interval(for: $0) },
            now: now
        )
        for provider in wanted { askedAt[AccountKey(provider).id] = now }
        let asked = accounts.filter { wanted.contains($0.provider) }
        let fetches = asked.map { fetch(for: $0, liveKey: false) }

        Task {
            let rawAnswers = await Self.fetchTogether(fetches)
            guard pass == self.currentPass else { return }

            var results: [BatchResult] = []
            for (account, raw) in zip(asked, rawAnswers) {
                guard pass == self.currentPass else { return }
                guard self.accepts(account) else { continue }
                let reconciled = await self.cache.reconciled(raw)
                results.append(BatchResult(provider: account.provider, raw: raw, fetched: reconciled))
            }

            guard pass == self.currentPass else { return }
            results.removeAll { !self.accepts(AccountKey($0.provider)) }
            for result in results {
                self.commit(result.fetched, raw: result.raw, for: AccountKey(result.provider).id)
            }
            self.isRefreshing = false
            self.refreshStartedAt = nil
            self.refreshingAccount = nil

            if Self.didAnythingMove(results, previous: previous) {
                self.signals.lastChange = self.clock()
            }

            if wanted.contains(.codex), self.accepts(AccountKey(.codex)) { self.refreshCodexResetCredits() }
            self.scheduleNext()
            self.runQueued(covering: accounts)
            MemoryReclaimer.scheduleReclaim(delay: 0.5)
        }
    }

    private func accepts(_ account: AccountKey) -> Bool {
        enabled.contains(account) && settings.isEnabled(account) && !invalidatedAccounts.contains(account)
    }

    private func canStart(_ account: AccountKey, pass: Int) -> Bool {
        pass == currentPass && accepts(account)
    }

    private func disownRequests(for account: AccountKey) {
        invalidatedAccounts.insert(account)
        queued.remove(account)
        queuedSettings.remove(account)
        if account == AccountKey(.codex) {
            codexResetCreditsAsk += 1
            codexResetCredits = nil
        }
    }

    private func invalidateReading(for account: AccountKey) {
        disownRequests(for: account)
        usage[account.id] = .unavailable(account, reason: .loading)
        diagnostics[account.id] = nil
        loginRevisions[account, default: 0] += 1
        let revision = loginRevision(for: account)
        cacheClears[account] = Task { [weak self, cache, previous = cacheClears[account]] in
            await previous?.value
            await cache.forget(account)
            guard self?.loginRevision(for: account) == revision else { return }
            self?.cacheClears[account] = nil
        }
    }

    func resetReading(for account: AccountKey) {
        invalidateReading(for: account)
        refresh(account)
    }

    func refresh(_ account: AccountKey) {
        guard !settings.needsProviderSelection, settings.isEnabled(account) else { return }
        if account.provider == .cursor { CursorKeychain.allowAsking() }
        if isRefreshing, let started = refreshStartedAt,
           clock().timeIntervalSince(started) > Self.passCeiling {
            isRefreshing = false
        }

        guard !isRefreshing else {
            queued.insert(account)
            return
        }
        isRefreshing = true
        refreshStartedAt = clock()
        refreshingAccount = account
        askedAt[account.id] = refreshStartedAt
        generation += 1
        currentPass = generation
        invalidatedAccounts.removeAll()
        let pass = generation

        let previous = usage[account.id]
        let startedAt = ContinuousClock.now
        let request = fetch(for: account, liveKey: true)

        Task {
            let raw = await request()
            guard pass == self.currentPass else { return }

            if self.accepts(account) {
                let reconciled = await self.cache.reconciled(raw)
                guard pass == self.currentPass else { return }
                if self.accepts(account) {
                    self.commit(reconciled, raw: raw, for: account.id)
                    if previous?.windows != reconciled.windows {
                        self.signals.lastChange = self.clock()
                    }
                }
            }

            let minimumFeedback = Duration.milliseconds(450)
            let elapsed = startedAt.duration(to: .now)
            if elapsed < minimumFeedback {
                try? await Task.sleep(for: minimumFeedback - elapsed)
            }

            guard pass == self.currentPass else { return }
            self.isRefreshing = false
            self.refreshStartedAt = nil
            self.refreshingAccount = nil
            if account == AccountKey(.codex), self.accepts(account) { self.refreshCodexResetCredits() }
            self.scheduleNext()
            self.runQueued(covering: [account])
            MemoryReclaimer.scheduleReclaim()
        }
    }

    private func fetch(for account: AccountKey, liveKey: Bool) -> UsageFetch {
        let provider = account.provider
        let key: String? = if liveKey {
            provider.keepsOwnCredential ? (apiKeys[provider] ?? services.storedKey(for: provider)) : nil
        } else {
            apiKeys[provider]
        }
        let work = services.fetch(for: account, key: key)
        return { [weak self, pass = currentPass, clear = cacheClears[account]] in
            await clear?.value
            guard await self?.canStart(account, pass: pass) == true else {
                return .unavailable(account, reason: .loading)
            }
            return await ResponseLog.capture(work)
        }
    }

    private nonisolated static func fetchTogether(_ fetches: [UsageFetch]) async -> [ProviderUsage] {
        await withTaskGroup(of: (Int, ProviderUsage).self) { group in
            for (index, fetch) in fetches.enumerated() {
                group.addTask { (index, await fetch()) }
            }
            var readings = [ProviderUsage?](repeating: nil, count: fetches.count)
            for await (index, reading) in group { readings[index] = reading }
            return readings.compactMap { $0 }
        }
    }

    private func runQueued(covering accounts: [AccountKey]) {
        if queuedFullPass {
            queuedFullPass = false
            queuedTimer.removeAll()
            queued.removeAll()
            queuedSettings.removeAll()
            refresh()
            return
        }

        while let account = queued.popFirst() {
            guard settings.isEnabled(account) else { continue }
            queuedSettings.remove(account)
            refresh(account)
            return
        }
        let edited = queuedSettings.intersection(enabled)
        queuedSettings.removeAll()
        if !edited.isEmpty {
            refresh(dueOnly: false, restrictingTo: edited)
            return
        }
        if !queuedTimer.isEmpty {
            let remaining = queuedTimer.intersection(enabled)
            queuedTimer.removeAll()
            if !remaining.isEmpty { refresh(dueOnly: true, restrictingTo: remaining) }
        }
    }

    private func commit(_ fetched: ProviderUsage, raw: ProviderUsage, for id: String) {
        guard let account = AccountKey(id: id), accepts(account) else { return }
        var fetched = fetched
        fetched.responses = []
        usage[id] = fetched
        diagnostics[id] = ConnectionDiagnostic(
            raw: raw.recordingSoleRoute(), displayed: fetched,
            previous: diagnostics[id], now: clock()
        )
    }

    func usage(for account: AccountKey) -> ProviderUsage {
        usage[account.id] ?? .unavailable(account, reason: .loading)
    }

    private func scheduleNext() {
        timer?.invalidate()
        guard !settings.needsProviderSelection else { return }

        signals.isPanelVisible = true
        signals.isConstrained = screensAsleep
            || ProcessInfo.processInfo.isLowPowerModeEnabled
            || [.serious, .critical].contains(ProcessInfo.processInfo.thermalState)

        let now = clock()
        let waits = settings.shownAccounts.map { account -> TimeInterval in
            let due = interval(for: account.provider)
            guard let asked = askedAt[account.id] else { return 0 }
            return max(due - now.timeIntervalSince(asked), 0)
        }
        let wait = Self.timerWait(
            primaryWaits: waits, fixed: settings.refreshInterval.seconds,
            adaptive: AdaptiveRefresh.interval(for: signals)
        )
        currentInterval = settings.refreshInterval.seconds
            ?? AdaptiveRefresh.interval(for: signals)

        let timer = Timer.scheduledTimer(withTimeInterval: wait, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh(dueOnly: true) }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func observe() {
        let workspace = NSWorkspace.shared.notificationCenter
        observers = [
            observe(NSWorkspace.screensDidSleepNotification, on: workspace) { $0.screensAsleep = true },
            observe(NSWorkspace.screensDidWakeNotification, on: workspace) { store in
                store.screensAsleep = false
                store.refresh()
            },
            observe(NSWorkspace.didWakeNotification, on: workspace) { $0.refresh() },
            observe(NetworkPath.returned) { $0.refresh() },
            observe(ProcessInfo.thermalStateDidChangeNotification) { $0.scheduleNext() },
            observe(.NSProcessInfoPowerStateDidChange) { $0.scheduleNext() },
        ]
    }

    private func observe(
        _ name: Notification.Name,
        on center: NotificationCenter = .default,
        handler: @escaping @MainActor (UsageStore) -> Void
    ) -> (center: NotificationCenter, token: any NSObjectProtocol) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                handler(self)
            }
        }
        return (center, token)
    }
}
