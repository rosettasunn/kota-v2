// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

/// Lightweight native SF Symbols wrapper, replacing the external KubaiIcons dependency.
enum PulseSymbol: String, Sendable {
    case arrowRight = "arrow.right"
    case calendar = "calendar"
    case calendarClock = "calendar.badge.clock"
    case chartBar = "chart.bar"
    case chartPie = "chart.pie"
    case chevronDown = "chevron.down"
    case chevronLeft = "chevron.left"
    case chevronRight = "chevron.right"
    case chevronUp = "chevron.up"
    case circleHalf = "circle.lefthalf.filled"
    case circleX = "xmark.circle.fill"
    case compass = "safari"
    case cpu = "cpu"
    case currencyDollar = "dollarsign.circle"
    case externalLink = "arrow.up.right.square"
    case eye = "eye"
    case eyeOff = "eye.slash"
    case folder = "folder"
    case folderPlus = "folder.badge.plus"
    case gear = "gearshape"
    case grid = "square.grid.2x2"
    case moon = "moon.fill"
    case questionMark = "questionmark.circle"
    case rotateCw = "arrow.clockwise"
    case sliders = "slider.horizontal.3"
    case star = "star"
    case sunMax = "sun.max.fill"
    case terminal = "terminal"
    case x = "xmark"
}

struct PulseIcon: View {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.backgroundProminence) private var prominence
    let symbol: PulseSymbol
    var size: CGFloat = 16
    var color: Color = .primary

    var body: some View {
        Image(systemName: symbol.rawValue)
            .font(.system(size: size * 0.85, weight: .medium))
            .foregroundStyle(prominence == .increased ? Color.white : color)
            .frame(width: size, height: size)
            .opacity(enabled ? 1 : 0.38)
    }

    @MainActor
    static func template(_ symbol: PulseSymbol, size: CGFloat = 15) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: size * 0.88, weight: .medium)
        let image = NSImage(systemSymbolName: symbol.rawValue, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        image?.isTemplate = true
        return image
    }
}
