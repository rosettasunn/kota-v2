// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

extension Provider.Billing {
    var sectionTitle: String {
        switch self {
        case .subscription: .localized("Subscriptions")
        case .api: .localized("API and pay-as-you-go")
        }
    }
}

enum SettingsPane: Hashable {
    case general
    case spend
    case account(AccountKey)

    var title: String {
        switch self {
        case .general: .localized("General")
        case .spend: .localized("Token spend")
        case .account(let account): account.provider.displayName
        }
    }

    var symbol: PulseSymbol {
        switch self {
        case .general: .sliders
        case .spend: .chartBar
        case .account: .cpu
        }
    }

    func title(in settings: AppSettings) -> String {
        if case .account(let account) = self { return settings.label(for: account) }
        return title
    }
}
