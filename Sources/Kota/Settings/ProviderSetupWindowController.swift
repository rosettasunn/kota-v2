// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

/// First-run service picker window; releases its window and SwiftUI tree immediately on close.
@MainActor
final class ProviderSetupWindowController {
    private var window: SettingsWindow?
    var onDispose: (() -> Void)?

    init(settings: AppSettings, providers: Set<Provider>, isInitial: Bool) {
        let window = SettingsWindow(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 520),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false
        )
        self.window = window
        window.isOpaque = false
        window.backgroundColor = .windowBackgroundColor
        window.titlebarAppearsTransparent = false
        window.appearance = settings.appearance.nsAppearance
        window.isReleasedWhenClosed = false
        window.onClose = { [weak self, weak window] in
            DispatchQueue.main.async { [weak self, weak window] in
                window?.contentView = nil
                if self?.window === window { self?.window = nil }
                self?.onDispose?()
            }
        }
        let ordered = providers.sorted {
            let left = settings.detectedProviders.contains($0)
            let right = settings.detectedProviders.contains($1)
            if left != right { return left }
            return $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending
        }
        window.contentView = NSHostingView(rootView: ProviderSetupView(
            settings: settings, providers: ordered, isInitial: isInitial,
            finish: { [weak window] selected in
                guard !isInitial || !selected.isEmpty else { return }
                window?.close()
                settings.applyProviderSelection(selected.intersection(providers), adding: !isInitial)
            },
            dismiss: { [weak window] in
                settings.dismissSuggestedProviders()
                window?.close()
            }
        ))
        refreshTitle()
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        window?.center()
        window?.makeKeyAndOrderFront(nil)
    }

    func close() { window?.close() }

    func refreshTitle() {
        window?.title = .localized("Choose services to monitor")
    }
}
