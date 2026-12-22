// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import Darwin

/// Reclaims freed but unreturned pages from libmalloc back to macOS so idle
/// physical footprint drops immediately after closing windows or scanning logs.
enum MemoryReclaimer {
    static func reclaim() {
        _ = malloc_zone_pressure_relief(nil, 0)
    }

    /// Runs a two-stage reclaim: an immediate pass after `delay`, and a follow-up
    /// pass after `followUp` to catch deferred CoreAnimation / CFNetwork / async
    /// deallocations on both main and background allocator magazines.
    static func scheduleReclaim(delay: TimeInterval = 0.5, followUp: TimeInterval = 3.0) {
        let runPass: @Sendable () -> Void = {
            DispatchQueue.main.async {
                reclaim()
            }
            DispatchQueue.global(qos: .utility).async {
                reclaim()
            }
        }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + delay, execute: runPass)
        if followUp > delay {
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + followUp) {
                NetworkSession.shared.flush {
                    runPass()
                }
            }
        }
    }
}

/// Pure AppKit entry point (avoids booting SwiftUI's AppGraph / hidden Settings
/// scene on launch when no window is open).
@main
enum PulseMain {
    @MainActor
    static func main() {
        if CommandLine.arguments.contains(StatusLineHook.modeArgument) {
            StatusLineHook.runAsStatusLine()
            exit(0)
        }

        if CommandLine.arguments.contains("--install-statusline") {
            print(StatusLineHook.install() ? "installed" : "failed")
            exit(0)
        }
        if CommandLine.arguments.contains("--uninstall-statusline") {
            print(StatusLineHook.uninstall() ? "uninstalled" : "failed")
            exit(0)
        }

        LegacyDefaults.migrateIfNeeded()

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
