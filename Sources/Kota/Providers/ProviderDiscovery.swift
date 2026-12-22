// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

extension Provider {
    static func installedOnThisMac(
        home: URL = URL(fileURLWithPath: NSHomeDirectory()),
        exists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) -> Set<Provider> {
        Set(allCases.filter { $0.discoveryPaths(home: home).contains(where: exists) })
    }

    private func discoveryPaths(home: URL) -> [String] {
        func local(_ path: String) -> String { home.appending(path: path).path }
        func app(_ name: String) -> [String] {
            ["/Applications/\(name).app", local("Applications/\(name).app")]
        }

        switch self {
        case .claudeCode:
            return [local(".claude"), local("Library/Application Support/Claude")] + app("Claude")
        case .codex:
            return [local(".codex")]
        case .antigravity:
            return app("Antigravity")
        case .gemini:
            return [local(".gemini")]
        case .cursor:
            return [local("Library/Application Support/Cursor/User/globalStorage/state.vscdb")]
        case .copilot:
            return []
        }
    }
}
