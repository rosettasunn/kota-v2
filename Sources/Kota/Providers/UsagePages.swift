// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

extension Provider {
    var usagePage: URL? {
        Self.usagePages[self].flatMap(URL.init(string:))
    }

    private static let usagePages: [Provider: String] = [
        .claudeCode: "https://claude.ai/settings/usage",
        .codex: "https://chatgpt.com/codex/settings/usage",
        .cursor: "https://cursor.com/dashboard?tab=usage",
        .copilot: "https://github.com/settings/copilot",
    ]
}
