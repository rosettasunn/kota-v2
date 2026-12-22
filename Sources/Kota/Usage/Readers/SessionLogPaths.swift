// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Resolves local Gemini CLI session log roots.
enum SessionLogPaths {
    static func inputs(client: String, home: URL, environment: [String: String]) -> [URL] {
        guard client == "gemini" else { return [] }
        let base = environment["GEMINI_CLI_HOME"].flatMap { value($0, home: home) }
            ?? home.appending(path: ".gemini")
        return [base.appending(path: "tmp")]
    }

    static func value(_ raw: String, home: URL) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed == "~" { return home }
        if trimmed.hasPrefix("~/") { return home.appending(path: String(trimmed.dropFirst(2))) }
        return URL(fileURLWithPath: trimmed)
    }
}
