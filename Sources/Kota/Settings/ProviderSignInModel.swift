// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import Foundation
import Observation

/// Handles GitHub Copilot device-code sign-in.
@MainActor
@Observable
final class ProviderSignInModel {
    private let store: UsageStore
    private let settings: AppSettings
    private let navigation: SettingsNavigation

    private(set) var copilotPrompt: GitHubDeviceLogin.Prompt?
    private(set) var copilotSignedIn = false
    private(set) var copilotMessage: String?
    @ObservationIgnored private var signInTask: Task<Void, Never>?

    var isBusy: Bool { signInTask != nil }

    init(store: UsageStore, settings: AppSettings, navigation: SettingsNavigation) {
        self.store = store
        self.settings = settings
        self.navigation = navigation
    }

    func seed(for account: AccountKey) {
        if account.provider == .copilot {
            copilotSignedIn = APIKeyStore.key(for: .copilot) != nil
        }
    }

    func startCopilotSignIn() {
        cancelSignIn()
        copilotMessage = nil
        let task = Task { [weak self] in
            guard let self else { return }
            defer { self.signInTask = nil }
            do {
                let prompt = try await GitHubDeviceLogin.start()
                self.copilotPrompt = prompt
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(prompt.userCode, forType: .string)
                NSWorkspace.shared.open(prompt.verificationURL)

                let token = try await GitHubDeviceLogin.awaitToken(prompt)
                guard APIKeyStore.setKey(token, for: .copilot) else {
                    self.copilotMessage = .localized("Couldn't save the key.")
                    self.copilotPrompt = nil
                    return
                }
                self.copilotPrompt = nil
                self.copilotSignedIn = true
                self.store.loadAPIKeys(for: AccountKey(.copilot))
                self.store.refresh(AccountKey(.copilot))
            } catch is CancellationError {
                self.copilotPrompt = nil
            } catch let failure as GitHubDeviceLogin.Failure {
                self.copilotPrompt = nil
                self.copilotMessage = failure.message
            } catch {
                self.copilotPrompt = nil
                self.copilotMessage = .localized("Sign-in failed.")
            }
        }
        signInTask = task
    }

    func signOutCopilot() {
        cancelSignIn()
        _ = APIKeyStore.setKey(nil, for: .copilot)
        copilotSignedIn = false
        copilotMessage = nil
        store.loadAPIKeys(for: AccountKey(.copilot))
        store.resetReading(for: AccountKey(.copilot))
    }

    func cancelSignIn() {
        signInTask?.cancel()
        signInTask = nil
        copilotPrompt = nil
    }
}
