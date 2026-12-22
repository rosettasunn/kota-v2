// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Ultra-lightweight (~2 KB) summary snapshot persisted beside Pulse's caches so
/// the menu bar popover can render Today / 7d / Month totals and sparklines in
/// <1 ms without decoding multi-MB `ledger-*.bin` or `archive-*.json` files.
struct MenuSpendGlance: Codable, Equatable, Sendable {
    struct Day: Codable, Equatable, Sendable {
        let date: Date
        let tokens: Int
        let cost: Double
        let unpricedTokens: Int
    }

    struct ProviderGlance: Codable, Equatable, Sendable {
        let days: [Day]
        let monthTokens: Int
        let monthCost: Double
        let monthUnpriced: Int
        let todayTokens: Int
        let todayCost: Double
        let todayUnpriced: Int
        let currency: String?
        let isCharged: Bool
    }

    let updatedAt: Date
    let agentCount: Int
    /// Last 31 calendar days across all agents, oldest first.
    let days: [Day]
    /// Today's local-hour token counts (0...23).
    let todayHours: [Int: Int]
    /// Per-provider compact history keyed by `Provider.rawValue`.
    let providers: [String: ProviderGlance]

    static var fileURL: URL {
        PulseStorage.directory.appending(path: "menu-glance.json")
    }

    static func load(from url: URL = fileURL) -> MenuSpendGlance? {
        autoreleasepool {
            guard
                let data = try? Data(contentsOf: url),
                let decoded = try? JSONDecoder().decode(MenuSpendGlance.self, from: data)
            else { return nil }
            return decoded
        }
    }

    static func save(_ glance: MenuSpendGlance, to url: URL = fileURL) {
        autoreleasepool {
            PulseStorage.prepare()
            guard let data = try? JSONEncoder().encode(glance) else { return }
            try? data.write(to: url, options: .atomic)
        }
    }

    /// Builds a ~2 KB glance from a finished `AgentLedgers.Snapshot`.
    static func build(from ledgers: [SpendAgent: UsageLedger], now: Date = Date(), calendar: Calendar = .current) -> MenuSpendGlance {
        let monthBounds = SpendSpan.month.bounds(custom: now...now, now: now, calendar: calendar)
        let monthSummary = SpendSummary.of(ledgers, starting: monthBounds.from, before: monthBounds.until, now: now, calendar: calendar)
        let todayBounds = SpendSpan.today.bounds(custom: now...now, now: now, calendar: calendar)
        let todaySummary = SpendSummary.of(ledgers, starting: todayBounds.from, before: todayBounds.until, now: now, calendar: calendar)

        let days = monthSummary.days.map {
            Day(date: $0.date, tokens: $0.tokens, cost: $0.cost, unpricedTokens: $0.unpricedTokens)
        }

        var providerMap: [String: ProviderGlance] = [:]
        for (agent, ledger) in ledgers {
            guard let provider = agent.provider, !ledger.days.isEmpty else { continue }
            let recent14 = ledger.recent(14).map {
                Day(date: $0.date, tokens: $0.tokens, cost: $0.cost, unpricedTokens: $0.unpricedTokens)
            }
            let month = ledger.total(overLast: 31)
            let today = ledger.today
            providerMap[provider.rawValue] = ProviderGlance(
                days: recent14,
                monthTokens: month.tokens,
                monthCost: month.cost,
                monthUnpriced: month.unpriced,
                todayTokens: today?.tokens ?? 0,
                todayCost: today?.cost ?? 0,
                todayUnpriced: today?.unpricedTokens ?? 0,
                currency: ledger.currency,
                isCharged: ledger.origin == .providerLogs
            )
        }

        return MenuSpendGlance(
            updatedAt: now,
            agentCount: monthSummary.agents.count,
            days: days,
            todayHours: todaySummary.hours,
            providers: providerMap
        )
    }

    /// Filters stored days for a menu bar time range (`today`, `7d`, `month`).
    func rangeTotals(for range: MenuSpendRange, now: Date = Date(), calendar: Calendar = .current)
        -> (tokens: Int, cost: Double, unpriced: Int, days: [Day])
    {
        let bounds = range.span.bounds(custom: now...now, now: now, calendar: calendar)
        let filtered = days.filter { day in
            if let from = bounds.from, day.date < from { return false }
            if let until = bounds.until, day.date >= until { return false }
            return true
        }
        var tokens = 0
        var cost = 0.0
        var unpriced = 0
        for d in filtered {
            tokens += d.tokens
            cost += d.cost
            unpriced += d.unpricedTokens
        }
        return (tokens, cost, unpriced, filtered)
    }
}
