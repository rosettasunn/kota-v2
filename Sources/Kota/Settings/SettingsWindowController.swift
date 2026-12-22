// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

/// Owns the settings window and fully disposes its NSWindow + SwiftUI NSHostingView
/// when closed so idle memory drops back to baseline.
@MainActor
final class SettingsWindowController {
    private let store: UsageStore
    private let settings: AppSettings
    private let dock: DockPresence
    private let onDispose: @MainActor () -> Void
    private var window: SettingsWindow?
    private let navigation = SettingsNavigation()

    init(
        store: UsageStore,
        settings: AppSettings,
        dock: DockPresence,
        onDispose: @escaping @MainActor () -> Void = {}
    ) {
        self.store = store
        self.settings = settings
        self.dock = dock
        self.onDispose = onDispose
    }

    func show(pane: SettingsPane? = nil) {
        navigation.isWindowVisible = true
        if let pane { navigation.open(pane) }
        let window = window ?? makeWindow()
        self.window = window

        let wasVisible = window.isVisible
        window.makeKeyAndOrderFront(nil)
        if !wasVisible { window.center() }
        dock.apply()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applyAppearance() {
        window?.appearance = settings.appearance.nsAppearance
    }

    private func makeWindow() -> SettingsWindow {
        let window = SettingsWindow(
            contentRect: NSRect(x: 0, y: 0, width: 840, height: 610),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Kota"
        window.minSize = NSSize(width: 720, height: 480)
        window.isOpaque = false
        window.backgroundColor = .windowBackgroundColor
        window.titlebarAppearsTransparent = false
        window.appearance = settings.appearance.nsAppearance
        window.isReleasedWhenClosed = false
        dock.track(window)
        window.onClose = { [weak self, weak window] in
            guard let self else { return }
            self.navigation.isWindowVisible = false
            self.dock.apply(closing: window)
            // Defer detachment to the next runloop turn so AppKit's close
            // animation finishes cleanly before ARC frees the window & hosting view.
            DispatchQueue.main.async { [weak self, weak window] in
                window?.contentView = nil
                if self?.window === window { self?.window = nil }
                self?.onDispose()
            }
        }
        window.contentView = NSHostingView(
            rootView: SettingsView(
                store: store,
                settings: settings,
                navigation: navigation
            )
        )
        return window
    }
}

extension NSWindow {
    func endFieldEditing(ifOutside event: NSEvent) {
        guard event.type == .leftMouseDown, let field = fieldBeingEdited() else { return }
        let box = field.convert(field.bounds, to: nil)
        if !box.contains(event.locationInWindow) { makeFirstResponder(nil) }
    }

    func fieldBeingEdited() -> NSView? {
        guard let editor = firstResponder as? NSText, editor.isFieldEditor else { return nil }
        if let field = (editor as? NSTextView)?.delegate as? NSView { return field }
        return editor.superview?.superview
    }
}

final class SettingsWindow: NSWindow {
    var onClose: (() -> Void)?

    override func close() {
        let callback = onClose
        onClose = nil
        callback?()
        super.close()
    }

    override func sendEvent(_ event: NSEvent) {
        endFieldEditing(ifOutside: event)
        super.sendEvent(event)
    }
}
