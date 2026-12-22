// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// Shared formatting helpers for quota windows, reset times, and credits.
enum UsageDetailCard {
    static func resetDescription(_ window: UsageWindow) -> String {
        if let expiry = window.nextExpiry, window.resetsAt.map({ expiry.at < $0 }) ?? true {
            return expiryText(expiry)
        }
        guard let resets = window.resetsAt else {
            return window.reportsLength ? window.lengthText : ""
        }
        let formatter = DateFormatter()
        formatter.locale = LocalizationSource.locale
        formatter.setLocalizedDateFormatFromTemplate(
            Calendar.current.isDateInToday(resets) ? "jmm" : "MMMdjmm"
        )
        return String.localized("Resets \(formatter.string(from: resets))")
    }

    static func updatedText(_ date: Date, now: Date = Date()) -> String {
        if now.timeIntervalSince(date) < 60 { return .localized("Updated just now") }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = LocalizationSource.locale
        formatter.unitsStyle = .short
        return .localized("Updated \(formatter.localizedString(for: date, relativeTo: now))")
    }

    static func resetCreditExpiryText(_ credits: CodexResetCredits) -> String? {
        guard case .available(let count, let expiry?) = credits, count > 0 else { return nil }
        let formatter = DateFormatter()
        formatter.locale = LocalizationSource.locale
        formatter.setLocalizedDateFormatFromTemplate("yMMMdjmm")
        return formatter.string(from: expiry)
    }

    static func resetCreditsText(_ credits: CodexResetCredits) -> String {
        switch credits {
        case .available(let count, _):
            count == 1 ? .localized("1 available") : .localized("\("\(count)") available")
        case .unreported:
            .localized("Not available")
        case .codexMissing:
            .localized("codex not found")
        }
    }

    nonisolated static func amountText(_ window: UsageWindow, remaining: Bool) -> String? {
        guard let amounts = window.amounts, amounts.limit > 0,
              let figure = remaining ? amounts.remaining : amounts.used
        else { return nil }
        if let currency = amounts.currency {
            return "\(Money.reported(max(figure, 0), code: currency)) / \(Money.reported(amounts.limit, code: currency))"
        }
        return "\(creditAmount(max(figure, 0))) / \(creditAmount(amounts.limit))"
    }

    nonisolated static func creditAmount(_ amount: Double) -> String {
        formattedCredits(amount, abbreviateAt: 1_000_000)
    }

    private static func expiryText(_ expiry: UsageWindow.Expiry) -> String {
        let formatter = DateFormatter()
        formatter.locale = LocalizationSource.locale
        formatter.setLocalizedDateFormatFromTemplate(
            Calendar.current.isDateInToday(expiry.at) ? "jmm" : "MMMd"
        )
        let date = formatter.string(from: expiry.at)
        if expiry.coversRemainder == true {
            if let lots = expiry.lots {
                return String.localized("All expire from \(date), in \(String(lots)) lots")
            }
            return String.localized("All expire \(date)")
        }
        if let total = expiry.totalAmount {
            return String.localized("From \(date): \(formattedCredits(total, abbreviateAt: 10_000)) credits expire in turn")
        }
        return String.localized("\(date): \(formattedCredits(expiry.amount, abbreviateAt: 10_000)) credits expire")
    }

    private nonisolated static func formattedCredits(_ amount: Double, abbreviateAt threshold: Double) -> String {
        guard amount.isFinite else { return "—" }
        if amount >= threshold {
            guard let count = Int(exactly: amount.rounded(.towardZero)) else { return "—" }
            return TokenCount.short(count)
        }
        return amount.formatted(.number.precision(.fractionLength(0...1)).locale(LocalizationSource.locale))
    }
}
