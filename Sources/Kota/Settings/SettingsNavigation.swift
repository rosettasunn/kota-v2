// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation
import Observation

@MainActor
@Observable
final class SettingsNavigation {
    var pane: SettingsPane = .general
    var isWindowVisible = false
    private(set) var requestID = UUID()

    func open(_ pane: SettingsPane) {
        self.pane = pane
        requestID = UUID()
    }
}
