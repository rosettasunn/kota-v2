// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Minimal helper kept for captured export directory layout.
enum CapturedUsageReaders {
    static func importRoot(home: URL, client: String) -> URL {
        home.appending(path: "Library/Application Support/Pulse/Imports/\(client)")
    }
}

/// Dispatches local Token Spend log readers for the retained clients.
enum AgentRecordReaders {
    struct Read: Sendable {
        let records: [AgentUsageRecord]
        let notes: [String]
        var readsOwnLog = false
    }

    static let supportedClients: Set<String> = [
        "gemini", "antigravity-cli", "antigravity-ide", "antigravity", "dsh", "cursor", "copilot",
    ]

    static func read(client: String, roots: [URL]) -> Read {
        if client == "dsh" {
            return DSHUsageReader.readWithNotes(roots: roots)
        }
        return Read(records: records(client: client, roots: roots), notes: [])
    }

    static func inputs(client: String, home: URL, environment: [String: String]) -> [URL] {
        switch client {
        case "gemini":
            return SessionLogPaths.inputs(client: "gemini", home: home, environment: environment)
        case "antigravity-cli", "antigravity-ide":
            return AntigravityCLIReader.inputs(client: client, home: home, environment: environment)
        case "antigravity":
            return [
                CapturedUsageReaders.importRoot(home: home, client: "antigravity"),
                home.appending(path: ".config/tokscale/antigravity-cache"),
            ]
        case "dsh":
            let base = StructuredLogSupport.directory(environment, "DSH_HOME") ?? home.appending(path: ".dsh")
            return StructuredLogSupport.unique([base.appending(path: "sessions")])
        case "cursor":
            return [
                CapturedUsageReaders.importRoot(home: home, client: "cursor"),
                home.appending(path: ".config/tokscale/cursor-cache"),
            ]
        case "copilot":
            return CopilotLogReader.inputs(client: "copilot", home: home, environment: environment)
        default:
            return []
        }
    }

    static func records(client: String, roots: [URL]) -> [AgentUsageRecord] {
        guard !Task.isCancelled else { return [] }
        switch client {
        case "gemini":
            return GeminiSessionReader.records(roots: roots)
        case "antigravity-cli", "antigravity-ide":
            return AntigravityCLIReader.records(roots: roots)
        case "antigravity":
            return CapturedAntigravityReader.records(roots: roots)
        case "dsh":
            return DSHUsageReader.records(roots: roots)
        case "cursor":
            return CapturedCursorReader.records(roots: roots)
        case "copilot":
            return CopilotLogReader.records(client: "copilot", roots: roots)
        default:
            return []
        }
    }
}
