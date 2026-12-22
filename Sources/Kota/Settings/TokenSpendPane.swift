// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import SwiftUI

struct TokenSpendPane: View {
    let settings: AppSettings
    @Bindable var model: SpendPaneModel
    let scroll: ScrollViewProxy

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsGroup(String.localized("Token spend")) {
                SettingsRow(
                    String.localized("Read local usage records"),
                    subtitle: String.localized("When enabled, scans local records and exports.")
                ) {
                    Toggle(String.localized("Read local usage records"), isOn: Binding(
                        get: { settings.readsTokenSpend },
                        set: { settings.readsTokenSpend = $0 }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                }
                if settings.readsTokenSpend, model.isScanningSpend, let progress = model.spendProgress {
                    SettingsRowDivider()
                    SettingsRow(String.localized("Reading \(progress.agent.displayName)…")) {
                        Text(verbatim: "\(progress.index + 1)/\(progress.total)")
                            .monospacedDigit()
                    }
                }
            }
            if settings.readsTokenSpend {
                TokenSpendView(
                    summary: model.spend,
                    focus: $model.spendFocus,
                    focused: model.focusedSpend,
                    modelFocus: $model.selectedModel,
                    modelSummary: model.modelSpend,
                    noRecords: model.spendNoRecords,
                    hasReadLimitations: model.spendHasReadLimitations,
                    span: Binding(
                        get: { settings.spendSpan },
                        set: { settings.spendSpan = $0 }
                    ),
                    customDays: Binding(
                        get: { settings.spendCustomDays },
                        set: { settings.spendCustomDays = $0 }
                    ),
                    activity: model.spendActivity,
                    activityView: Binding(
                        get: { settings.spendActivityView },
                        set: { settings.spendActivityView = $0 }
                    ),
                    isLoading: model.isScanningSpend,
                    isSummarizing: model.summaryIsPending,
                    refresh: { model.spendRescan += 1 }
                )
            }
        }
        .onChange(of: model.spendFocus) { _, agent in
            model.selectedModel = nil
            if agent != nil { scroll.scrollTo("agentHeader", anchor: .top) }
        }
        .onChange(of: model.selectedModel) { old, new in
            if new != nil {
                scroll.scrollTo("heading", anchor: .top)
            } else if old != nil {
                scroll.scrollTo("models", anchor: .top)
            }
        }
    }
}
