// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

/// Lightweight menu-bar-only app delegate. The status bar popover and settings
/// window are created on demand and torn down on close to keep idle RSS minimal.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    let settings: AppSettings
    private lazy var store = UsageStore(settings: settings)
    private lazy var rateKeeper = ExchangeRateKeeper(settings: settings)
    private let dashboard = MenuDashboardModel()
    private var menuBarGeneration = 0
    private var startedMonitoring = false

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var settingsWindow: SettingsWindowController?
    private var providerSetupWindow: ProviderSetupWindowController?
    private lazy var dock = DockPresence(settings: settings)
    private var preparedClaude = false

    override convenience init() {
        self.init(settings: .restored())
    }

    init(settings: AppSettings) {
        self.settings = settings
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Zero out default URLCache so HTTP responses never linger in RAM.
        URLCache.shared = URLCache(memoryCapacity: 0, diskCapacity: 0)
        NSApplication.shared.setActivationPolicy(.accessory)
        NSApplication.shared.appearance = settings.appearance.nsAppearance
        signal(SIGPIPE, SIG_IGN)

        PulseStorage.removeSupersededFiles()
        LoginItem.adoptBundleIfNeeded()
        LoginItem.applyDefaultOnFirstRun()
        LoginItem.repairPathIfNeeded()
        Task { await LoginItem.refreshState() }

        rateKeeper.start()

        settings.onMenuBarIconChange = { [weak self] in
            self?.showMenuBarReading()
        }
        settings.onAppearanceChange = { [weak self] in
            self?.applyAppearance()
        }
        settings.onChange = { [weak self] change in
            self?.settingsChanged(change)
        }

        setupMenuBarItem()

        if settings.needsProviderSelection {
            showProviderSelection(providers: Set(Provider.builtIn), isInitial: true)
        } else {
            startMonitoring()
            if !settings.suggestedProviders.isEmpty {
                showProviderSelection(providers: settings.suggestedProviders, isInitial: false)
            }
        }
        MemoryReclaimer.scheduleReclaim(delay: 2.0, followUp: 7.0)
    }

    private func applyAppearance() {
        let appearance = settings.appearance.nsAppearance
        NSApplication.shared.appearance = appearance
        popover?.appearance = appearance
        settingsWindow?.applyAppearance()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard DockQuit.isFromDock(NSAppleEventManager.shared().currentAppleEvent) else { return .terminateNow }
        dock.closeWindows()
        return .terminateCancel
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if settings.needsProviderSelection {
            if let chooser = providerSetupWindow {
                chooser.show()
            } else {
                showProviderSelection(providers: Set(Provider.builtIn), isInitial: true)
            }
        } else {
            showSettings()
        }
        return false
    }

    private func showProviderSelection(providers: Set<Provider>, isInitial: Bool) {
        let window = ProviderSetupWindowController(settings: settings, providers: providers, isInitial: isInitial)
        window.onDispose = { [weak self] in
            self?.providerSetupWindow = nil
        }
        providerSetupWindow = window
        window.show()
    }

    private func settingsChanged(_ change: AppSettings.UsageChange) {
        if change == .schedule {
            if startedMonitoring { store.settingsChanged(change) }
            return
        }
        providerSetupWindow?.refreshTitle()
        guard !settings.needsProviderSelection else { return }
        if !startedMonitoring {
            providerSetupWindow?.close()
            startMonitoring()
        } else {
            store.settingsChanged(change)
            if change == .selection || change == .all { prepareClaudeIfSelected() }
        }
    }

    private func startMonitoring() {
        guard !settings.needsProviderSelection, !startedMonitoring else { return }
        startedMonitoring = true
        store.start()
        prepareClaudeIfSelected()
    }

    private func prepareClaudeIfSelected() {
        let claude = AccountKey(.claudeCode)
        guard settings.isEnabled(claude), !preparedClaude else { return }
        preparedClaude = true
        Task { [weak self] in
            guard let self else { return }
            guard self.settings.isEnabled(claude) else {
                self.preparedClaude = false
                return
            }
            StatusLineHook.repairPathIfNeeded()
            ClaudeDesktopSession.requestPermissionAtLaunch(
                willBeUsed: [.automatic, .desktopApp].contains(self.settings.source(for: claude))
            ) { [weak self] in
                guard let self, self.settings.isEnabled(claude) else { return }
                self.store.refresh(claude)
            }
            StatusLineHook.offerOnFirstRun(willBeUsed: self.settings.isEnabled(claude))
        }
    }

    // MARK: - Menu Bar Popover & Right-Click Menu

    private func setupMenuBarItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item
        showMenuBarReading()
    }

    private func showMenuBarReading() {
        guard let button = statusItem?.button else { return }
        menuBarGeneration += 1
        let generation = menuBarGeneration
        let (reading, remaining, style, label) = withObservationTracking {
            let reading = settings.showsUsageInMenuBar
                ? MenuBarReading.choose(
                    among: settings.shownAccounts,
                    chosen: settings.menuBarAccount.flatMap(AccountKey.init(id:)),
                    usage: store.usage(for:),
                    warningAt: AppSettings.defaultWarningThreshold
                )
                : nil
            return (reading, settings.showsRemaining, settings.menuBarStyle,
                    reading.map { settings.label(for: $0.account) })
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self, self.menuBarGeneration == generation else { return }
                self.showMenuBarReading()
            }
        }

        MenuBarReading.draw(reading, remaining: remaining, style: style, label: label, on: button)
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            popover?.performClose(nil)
            showContextMenu(on: sender)
            return
        }
        togglePopover(from: sender)
    }

    private func togglePopover(from button: NSStatusBarButton) {
        if let popover, popover.isShown {
            popover.performClose(nil)
            return
        }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.appearance = settings.appearance.nsAppearance

        let root = MenuDashboard(
            store: store,
            settings: settings,
            model: dashboard,
            onResize: { [weak popover] size in
                guard let popover, size.width > 0, size.height > 0, popover.contentSize != size else { return }
                popover.contentSize = size
            },
            onRefresh: { [weak self] in
                self?.refreshAll()
            },
            onOpenSettings: { [weak self, weak popover] in
                popover?.performClose(nil)
                if self?.settings.needsProviderSelection == true {
                    self?.chooseServices()
                } else {
                    self?.openSettingsFromMenu()
                }
            },
            onOpenTokenSpend: { [weak self, weak popover] in
                popover?.performClose(nil)
                self?.openTokenSpendFromMenu()
            },
            onOpenAccount: { [weak self, weak popover] account in
                popover?.performClose(nil)
                self?.showSettings(pane: .account(account))
            }
        )

        let controller = NSHostingController(rootView: root)
        controller.sizingOptions = .preferredContentSize
        popover.contentViewController = controller
        self.popover = popover

        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    /// Tear down the popover's SwiftUI view controller on close to keep idle RAM low.
    func popoverDidClose(_ notification: Notification) {
        dashboard.releaseMemory()
        popover?.contentViewController = nil
        popover = nil
        if settingsWindow == nil {
            LobeIconStore.releaseMemory()
            Task {
                await AgentLedgers.shared.releaseMemory()
                await UsageLedgerReader.shared.releaseMemory()
                await ModelPrices.shared.releaseMemory()
                MemoryReclaimer.scheduleReclaim()
            }
        } else {
            MemoryReclaimer.scheduleReclaim()
        }
    }

    private func showContextMenu(on button: NSStatusBarButton) {
        let menu = NSMenu()

        let spendItem = NSMenuItem(
            title: .localized("Token spend"),
            action: #selector(openTokenSpendFromMenu),
            keyEquivalent: "t"
        )
        spendItem.target = self
        spendItem.image = PulseIcon.template(.chartBar)
        menu.addItem(spendItem)

        let settingsItem = NSMenuItem(
            title: .localized("Settings…"),
            action: #selector(openSettingsFromMenu),
            keyEquivalent: ","
        )
        settingsItem.target = self
        settingsItem.image = PulseIcon.template(.gear)
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quit = NSMenuItem(
            title: .localized("Quit Pulse"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        quit.target = NSApp
        menu.addItem(quit)

        statusItem?.menu = menu
        button.performClick(nil)
        statusItem?.menu = nil
    }

    @objc private func refreshAll() {
        store.refresh()
    }

    @objc private func chooseServices() {
        providerSetupWindow?.close()
        showProviderSelection(providers: Set(Provider.builtIn), isInitial: true)
    }

    @objc private func openTokenSpendFromMenu() {
        showSettings(pane: .spend)
    }

    @objc private func openSettingsFromMenu() {
        showSettings(pane: nil)
    }

    func showSettings(pane: SettingsPane? = nil) {
        let controller = settingsWindow ?? SettingsWindowController(
            store: store,
            settings: settings,
            dock: dock,
            onDispose: { [weak self] in
                self?.settingsWindow = nil
                LobeIconStore.releaseMemory()
                Task {
                    await AgentLedgers.shared.releaseMemory()
                    await UsageLedgerReader.shared.releaseMemory()
                    await ModelPrices.shared.releaseMemory()
                    MemoryReclaimer.scheduleReclaim()
                }
            }
        )
        settingsWindow = controller
        controller.show(pane: pane)
    }
}
