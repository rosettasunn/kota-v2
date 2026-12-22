// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class ConnectionRepairModel {
    private let store: UsageStore
    private let signIn: ProviderSignInModel
    private(set) var messages: [String: String] = [:]
    var hookGeneration = 0

    var isHookInstalled: Bool {
        _ = hookGeneration
        return StatusLineHook.isInstalled
    }

    init(store: UsageStore, signIn: ProviderSignInModel) {
        self.store = store
        self.signIn = signIn
    }

    func repair(_ remedy: ConnectionRemedy, for account: AccountKey) {
        messages[account.id] = nil
        switch remedy {
        case .signIn:
            if account.provider == .copilot {
                signIn.startCopilotSignIn()
            }
        case .connectStatusLine:
            if StatusLineHook.install() {
                store.refresh(account)
            } else {
                messages[account.id] = .localized("Couldn't update Claude Code's settings.")
            }
        case .openApp(let name):
            let opened = ConnectionRemedy.bundleNames(for: name).contains { bundle in
                let paths = ["/Applications/\(bundle).app", NSHomeDirectory() + "/Applications/\(bundle).app"]
                if let path = paths.first(where: { FileManager.default.fileExists(atPath: $0) }) {
                    NSWorkspace.shared.open(URL(fileURLWithPath: path))
                    return true
                }
                return false
            }
            if !opened {
                messages[account.id] = .localized("\(name) wasn't found in Applications.")
            }
        case .copyCommand(let command):
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(command, forType: .string)
            messages[account.id] = .localized("Copied “\(command)”. Run it in Terminal.")
        case .retry:
            store.refresh(account)
        case .help:
            NSWorkspace.shared.open(ConnectionRemedy.helpURL(for: account.provider))
        }
    }
}
