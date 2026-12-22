// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

@MainActor
final class AccountFlows {
    let signIn: ProviderSignInModel
    let repairs: ConnectionRepairModel

    init(
        store: UsageStore,
        settings: AppSettings,
        navigation: SettingsNavigation,
        history: AccountHistoryModel
    ) {
        let signIn = ProviderSignInModel(store: store, settings: settings, navigation: navigation)
        self.signIn = signIn
        self.repairs = ConnectionRepairModel(store: store, signIn: signIn)
    }

    func seed(for account: AccountKey) {
        signIn.seed(for: account)
    }
}
