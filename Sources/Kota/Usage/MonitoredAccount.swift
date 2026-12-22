// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Identifies a monitored provider account (single primary account per provider).
struct AccountKey: Hashable, Codable, Sendable, Identifiable {
    let provider: Provider
    let slot: String

    init(_ provider: Provider, slot: String = "") {
        self.provider = provider
        self.slot = slot
    }

    var id: String { slot.isEmpty ? provider.rawValue : "\(provider.rawValue)#\(slot)" }
    var isPrimary: Bool { slot.isEmpty }

    init?(id: String) {
        let parts = id.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)
        guard let first = parts.first, let provider = Provider(rawValue: String(first)) else { return nil }
        // Only primary accounts exist in the slim build.
        guard parts.count == 1 || parts[1].isEmpty else { return nil }
        self.init(provider)
    }
}
