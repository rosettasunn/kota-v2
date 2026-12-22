// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

struct LobeIconView: View {
    let resource: String
    let size: CGFloat

    init(provider: Provider, size: CGFloat) {
        self.resource = provider.iconResource
        self.size = size
    }

    init(account: AccountKey, size: CGFloat) {
        self.resource = account.provider.iconResource
        self.size = size
    }

    init(resource: String, size: CGFloat) {
        self.resource = resource
        self.size = size
    }

    var body: some View {
        Group {
            if let image = LobeIconStore.image(named: resource) {
                Image(nsImage: image)
                    .resizable()
                    .renderingMode(image.isTemplate ? .template : .original)
                    .scaledToFit()
            } else {
                PulseIcon(symbol: .questionMark, size: size)
                    .allowsHitTesting(false)
                    .opacity(0.5)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Loads bundled SVG brand marks on demand at a compact raster size (64x64 pt).
@MainActor
enum LobeIconStore {
    private static let renderSize = NSSize(width: 64, height: 64)
    private static var images: [String: NSImage] = [:]

    static func image(named name: String) -> NSImage? {
        if let cached = images[name] { return cached }
        guard
            let url = Bundle.module.url(forResource: name, withExtension: "svg"),
            let image = NSImage(contentsOf: url)
        else {
            return nil
        }
        image.size = renderSize
        image.isTemplate = true
        images[name] = image
        return image
    }

    static func image(for provider: Provider) -> NSImage? {
        image(named: provider.iconResource)
    }

    /// Releases cached SVG-backed NSImages (and their CoreSVG DOM trees) when idle.
    static func releaseMemory() {
        images.removeAll()
    }
}
