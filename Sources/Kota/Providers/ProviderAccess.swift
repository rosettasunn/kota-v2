// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

extension Provider {
    var monitoringAccessDescription: String {
        switch self {
        case .claudeCode:
            .localized("Reads Claude Code's saved login from Keychain or its credentials file. May ask for Keychain access, including Claude Desktop's cookie storage.")
        case .codex:
            .localized("Reads ~/.codex/auth.json and may run codex app-server with its saved login. Pulse does not request Keychain access.")
        case .antigravity:
            .localized("Reads the running editor's local language server and connection token, or runs the agy CLI with its saved login. Pulse does not request Keychain access.")
        case .gemini:
            .localized("Reads the login saved in ~/.gemini/oauth_creds.json. No Keychain prompt.")
        case .copilot:
            .localized("Uses the GitHub login you connect in Settings. No Keychain prompt.")
        case .cursor:
            .localized("Reads the login saved in Grok Build's local database. No Keychain prompt.")
        }
    }
}
