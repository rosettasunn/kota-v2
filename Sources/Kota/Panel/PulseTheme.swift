// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import AppKit
import SwiftUI

/// Apple-native macOS minimalist design tokens and lightweight SwiftUI primitives.
///
/// Built around neutral Zinc Light/Dark surfaces, ultra-subtle hairlines (`black/8%`
/// and `white/9%`), emerald/amber/rose semantic quota bars,
/// low-saturation brand micro-glow distribution bars, smooth cubic Bezier sparklines,
/// and native `cubic-bezier(0.22, 1, 0.36, 1)` motion.
enum PulseTheme {
    enum Radius {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 8
        static let md: CGFloat = 10
        static let lg: CGFloat = 12
        static let xl: CGFloat = 16
    }

    /// Unified typography scale across popover and settings views.
    enum Font {
        static let micro = SwiftUI.Font.system(size: 10)
        static let microMedium = SwiftUI.Font.system(size: 10, weight: .medium)
        static let microSemibold = SwiftUI.Font.system(size: 10, weight: .semibold)
        static let pill = SwiftUI.Font.system(size: 10.5, weight: .medium)
        static let pillSemibold = SwiftUI.Font.system(size: 10.5, weight: .semibold)
        static let pillMono = SwiftUI.Font.system(size: 10.5, weight: .medium, design: .monospaced)
        static let caption = SwiftUI.Font.system(size: 11)
        static let captionMono = SwiftUI.Font.system(size: 11, design: .monospaced)
        static let captionSemibold = SwiftUI.Font.system(size: 11, weight: .semibold)
        static let subtitle = SwiftUI.Font.system(size: 11.5)
        static let section = SwiftUI.Font.system(size: 11.5, weight: .medium)
        static let body = SwiftUI.Font.system(size: 12)
        static let bodyMedium = SwiftUI.Font.system(size: 12, weight: .medium)
        static let bodySemibold = SwiftUI.Font.system(size: 12, weight: .semibold)
        static let row = SwiftUI.Font.system(size: 13)
        static let rowTitle = SwiftUI.Font.system(size: 13, weight: .medium)
        static let rowSemibold = SwiftUI.Font.system(size: 13, weight: .semibold)
        static let paneTitle = SwiftUI.Font.system(size: 14.5, weight: .semibold)
        static let metric = SwiftUI.Font.system(size: 17, weight: .semibold)
        static let hero = SwiftUI.Font.system(size: 20, weight: .semibold)
        static let display = SwiftUI.Font.system(size: 28, weight: .semibold)
    }

    enum Motion {
        static let easeOut = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.45)
        static let standard = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.22)
        static let quick = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.14)
    }

    enum NSColors {
        // Unified transparent/translucent layering over native macOS frosted glass.
        static let canvas = NSColor.clear
        static let shell = adaptive(light: 0xFFFFFF, lightAlpha: 0.72, dark: 0x18181B, darkAlpha: 0.72)
        static let card = NSColor.clear
        static let surface = NSColor.clear
        static let surfaceHover = adaptive(light: 0x000000, lightAlpha: 0.06, dark: 0xFFFFFF, darkAlpha: 0.09)
        static let codeBg = adaptive(light: 0x000000, lightAlpha: 0.05, dark: 0xFFFFFF, darkAlpha: 0.06)

        static let border = adaptive(light: 0x000000, lightAlpha: 0.09, dark: 0xFFFFFF, darkAlpha: 0.11)
        static let surfaceBorder = adaptive(light: 0x000000, lightAlpha: 0.07, dark: 0xFFFFFF, darkAlpha: 0.09)
        static let divider = adaptive(light: 0x000000, lightAlpha: 0.08, dark: 0xFFFFFF, darkAlpha: 0.09)
        static let borderHover = adaptive(light: 0x000000, lightAlpha: 0.16, dark: 0xFFFFFF, darkAlpha: 0.18)

        static let segBg = adaptive(light: 0x000000, lightAlpha: 0.06, dark: 0xFFFFFF, darkAlpha: 0.08)
        static let segBorder = adaptive(light: 0x000000, lightAlpha: 0.06, dark: 0xFFFFFF, darkAlpha: 0.08)
        static let segActive = adaptive(light: 0xFFFFFF, lightAlpha: 0.78, dark: 0xFFFFFF, darkAlpha: 0.18)

        static let track = adaptive(light: 0x000000, lightAlpha: 0.12, dark: 0xFFFFFF, darkAlpha: 0.16)

        static let text = adaptive(light: 0x18181B, dark: 0xF4F4F5)
        static let textSecondary = adaptive(light: 0x3F3F46, dark: 0xE4E4E7)
        static let muted = adaptive(light: 0x71717A, dark: 0xA1A1AA)
        static let subtle = adaptive(light: 0xA1A1AA, dark: 0x71717A)

        static let primary = adaptive(light: 0x18181B, dark: 0xF4F4F5)
        static let onPrimary = adaptive(light: 0xFFFFFF, dark: 0x09090B)

        static let healthyBar = adaptive(light: 0x10B981, dark: 0x34D399)
        static let amberBar = adaptive(light: 0xF59E0B, dark: 0xFBBF24)
        static let roseBar = adaptive(light: 0xF43F5E, dark: 0xFB7185)
        static let roseDeep = adaptive(light: 0xBE123C, dark: 0xE11D48)

        static let emeraldText = adaptive(light: 0x047857, dark: 0x34D399)
        static let emeraldBg = adaptive(light: 0xECFDF5, lightAlpha: 1.0, dark: 0x10B981, darkAlpha: 0.12)
        static let emeraldDot = adaptive(light: 0x10B981, dark: 0x34D399)

        static let amberText = adaptive(light: 0xB45309, dark: 0xFBBF24)
        static let amberBg = adaptive(light: 0xFFFBEB, lightAlpha: 1.0, dark: 0xF59E0B, darkAlpha: 0.15)

        static let roseText = adaptive(light: 0xE11D48, dark: 0xFB7185)
        static let roseBg = adaptive(light: 0xFFF1F2, lightAlpha: 1.0, dark: 0xF43F5E, darkAlpha: 0.15)

        static let infoText = adaptive(light: 0x2563EB, dark: 0x60A5FA)
        static let infoBg = adaptive(light: 0xEFF6FF, lightAlpha: 1.0, dark: 0x3B82F6, darkAlpha: 0.14)

        static let sparkStroke = adaptive(light: 0x10B981, dark: 0x34D399)
        static let shadow = adaptive(light: 0x000000, lightAlpha: 0.06, dark: 0x000000, darkAlpha: 0.32)

        static func adaptive(
            light: UInt32, lightAlpha: CGFloat = 1,
            dark: UInt32, darkAlpha: CGFloat = 1
        ) -> NSColor {
            NSColor(name: nil) { appearance in
                let isLight = appearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua
                let hex = isLight ? light : dark
                let alpha = isLight ? lightAlpha : darkAlpha
                // Use Display-P3 (native Apple display color space) so CoreGraphics
                // skips allocating extra 352KB sRGB->P3 ColorSync LUTs per transform.
                return NSColor(
                    displayP3Red: CGFloat((hex >> 16) & 0xFF) / 255,
                    green: CGFloat((hex >> 8) & 0xFF) / 255,
                    blue: CGFloat(hex & 0xFF) / 255,
                    alpha: alpha
                )
            }
        }
    }

    enum Color {
        static let canvas = SwiftUI.Color(nsColor: NSColors.canvas)
        static let shell = SwiftUI.Color(nsColor: NSColors.shell)
        static let card = SwiftUI.Color(nsColor: NSColors.card)
        static let surface = SwiftUI.Color(nsColor: NSColors.surface)
        static let surfaceHover = SwiftUI.Color(nsColor: NSColors.surfaceHover)
        static let codeBg = SwiftUI.Color(nsColor: NSColors.codeBg)

        static let border = SwiftUI.Color(nsColor: NSColors.border)
        static let surfaceBorder = SwiftUI.Color(nsColor: NSColors.surfaceBorder)
        static let divider = SwiftUI.Color(nsColor: NSColors.divider)
        static let borderHover = SwiftUI.Color(nsColor: NSColors.borderHover)

        static let segBg = SwiftUI.Color(nsColor: NSColors.segBg)
        static let segBorder = SwiftUI.Color(nsColor: NSColors.segBorder)
        static let segActive = SwiftUI.Color(nsColor: NSColors.segActive)

        static let track = SwiftUI.Color(nsColor: NSColors.track)

        static let text = SwiftUI.Color(nsColor: NSColors.text)
        static let textSecondary = SwiftUI.Color(nsColor: NSColors.textSecondary)
        static let muted = SwiftUI.Color(nsColor: NSColors.muted)
        static let subtle = SwiftUI.Color(nsColor: NSColors.subtle)

        static let primary = SwiftUI.Color(nsColor: NSColors.primary)
        static let onPrimary = SwiftUI.Color(nsColor: NSColors.onPrimary)

        static let healthyBar = SwiftUI.Color(nsColor: NSColors.healthyBar)
        static let amberBar = SwiftUI.Color(nsColor: NSColors.amberBar)
        static let roseBar = SwiftUI.Color(nsColor: NSColors.roseBar)
        static let roseDeep = SwiftUI.Color(nsColor: NSColors.roseDeep)

        static let emeraldText = SwiftUI.Color(nsColor: NSColors.emeraldText)
        static let emeraldBg = SwiftUI.Color(nsColor: NSColors.emeraldBg)
        static let emeraldDot = SwiftUI.Color(nsColor: NSColors.emeraldDot)

        static let amberText = SwiftUI.Color(nsColor: NSColors.amberText)
        static let amberBg = SwiftUI.Color(nsColor: NSColors.amberBg)

        static let roseText = SwiftUI.Color(nsColor: NSColors.roseText)
        static let roseBg = SwiftUI.Color(nsColor: NSColors.roseBg)

        static let infoText = SwiftUI.Color(nsColor: NSColors.infoText)
        static let infoBg = SwiftUI.Color(nsColor: NSColors.infoBg)

        static let sparkStroke = SwiftUI.Color(nsColor: NSColors.sparkStroke)
        static let shadow = SwiftUI.Color(nsColor: NSColors.shadow)
    }

    /// Subtle brand micro-glow accents in native Display-P3 color space.
    enum Brand {
        static let anthropic = SwiftUI.Color(.displayP3, red: 0.851, green: 0.467, blue: 0.341) // #D97757
        static let google = SwiftUI.Color(.displayP3, red: 0.259, green: 0.522, blue: 0.957)    // #4285F4
        static let openai = SwiftUI.Color(.displayP3, red: 0.063, green: 0.639, blue: 0.498)    // #10A37F
        static let deepseek = SwiftUI.Color(.displayP3, red: 0.388, green: 0.400, blue: 0.945)  // #6366F1
        static let copilot = SwiftUI.Color(.displayP3, red: 0.545, green: 0.361, blue: 0.965)   // #8B5CF6
        static let cursor = SwiftUI.Color(.displayP3, red: 0.055, green: 0.647, blue: 0.914)    // #0EA5E9
        static let opencode = SwiftUI.Color(.displayP3, red: 0.961, green: 0.620, blue: 0.043)  // #F59E0B
        static let neutral = SwiftUI.Color(.displayP3, red: 0.529, green: 0.529, blue: 0.576)   // #878793

        static func color(for provider: Provider) -> SwiftUI.Color {
            switch provider {
            case .claudeCode: anthropic
            case .codex: openai
            case .antigravity, .gemini: google
            case .copilot: copilot
            case .cursor: cursor
            }
        }

        static func color(for agent: SpendAgent) -> SwiftUI.Color {
            switch agent {
            case .claudeCode: anthropic
            case .codex: openai
            case .antigravity, .antigravityIDE, .antigravityCLI, .gemini: google
            case .copilot: copilot
            case .cursor: cursor
            case .openCode: opencode
            case .dsh: deepseek
            }
        }

        static func color(forModel name: String) -> SwiftUI.Color {
            let lower = name.lowercased()
            if lower.contains("claude") || lower.contains("sonnet") || lower.contains("opus") || lower.contains("haiku") {
                return anthropic
            }
            if lower.contains("gemini") || lower.contains("gemma") || lower.contains("antigravity") {
                return google
            }
            if lower.contains("gpt") || lower.contains("o1") || lower.contains("o3") || lower.contains("o4") || lower.contains("codex") {
                return openai
            }
            if lower.contains("deepseek") {
                return deepseek
            }
            if lower.contains("cursor") {
                return cursor
            }
            return neutral
        }
    }
}

/// Native macOS `NSVisualEffectView` backing for unified translucent glass surfaces.
struct NativeVisualEffect: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .popover
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var state: NSVisualEffectView.State = .active

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
    }
}

/// Compact semantic status pill (emerald healthy / amber warning / rose critical / neutral).
struct StatusPill: View {
    enum Tone {
        case neutral, healthy, warning, critical, info

        var foreground: Color {
            switch self {
            case .neutral: PulseTheme.Color.muted
            case .healthy: PulseTheme.Color.emeraldText
            case .warning: PulseTheme.Color.amberText
            case .critical: PulseTheme.Color.roseText
            case .info: PulseTheme.Color.infoText
            }
        }

        var background: Color {
            switch self {
            case .neutral: PulseTheme.Color.segBg
            case .healthy: PulseTheme.Color.emeraldBg
            case .warning: PulseTheme.Color.amberBg
            case .critical: PulseTheme.Color.roseBg
            case .info: PulseTheme.Color.infoBg
            }
        }
    }

    let text: String
    var tone: Tone = .neutral
    var dot: Bool = false
    var mono: Bool = false

    var body: some View {
        HStack(spacing: 4.5) {
            if dot {
                Circle()
                    .fill(tone.foreground)
                    .frame(width: 5, height: 5)
            }
            Text(verbatim: text)
                .font(mono ? PulseTheme.Font.pillMono : PulseTheme.Font.pill)
                .monospacedDigit()
                .lineLimit(1)
        }
        .foregroundStyle(tone.foreground)
        .padding(.horizontal, 6.5)
        .padding(.vertical, 2)
        .background(tone.background, in: RoundedRectangle(cornerRadius: PulseTheme.Radius.xs, style: .continuous))
    }
}

/// Compact flat icon alignment frame (no card box).
struct PulseIconContainer<Content: View>: View {
    var size: CGFloat = 20
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(width: size, height: size)
    }
}

/// Crisp section caption (`11.5pt`, medium, muted).
struct PulseSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(PulseTheme.Font.section)
            .foregroundStyle(PulseTheme.Color.muted)
    }
}

/// Native-feeling monochrome secondary / primary button style.
struct PulseButtonStyle: ButtonStyle {
    enum Variant { case secondary, primary }
    var variant: Variant = .secondary
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        let isPrimary = variant == .primary
        let bg: Color = {
            if isPrimary {
                return configuration.isPressed ? PulseTheme.Color.primary.opacity(0.85) : PulseTheme.Color.primary
            }
            if configuration.isPressed || hovered {
                return PulseTheme.Color.surfaceHover
            }
            return PulseTheme.Color.card
        }()
        let fg: Color = isPrimary ? PulseTheme.Color.onPrimary : PulseTheme.Color.text
        let stroke: Color = isPrimary ? .clear : (hovered ? PulseTheme.Color.borderHover : PulseTheme.Color.border)

        configuration.label
            .font(PulseTheme.Font.bodyMedium)
            .foregroundStyle(fg)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(bg, in: RoundedRectangle(cornerRadius: PulseTheme.Radius.sm, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: PulseTheme.Radius.sm, style: .continuous)
                    .strokeBorder(stroke, lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .onHover { hovered = $0 }
            .animation(PulseTheme.Motion.quick, value: hovered)
    }
}

/// Subtle hoverable icon button matching macOS popover toolbars.
struct PulseIconButton: View {
    let symbol: PulseSymbol
    let help: String
    var iconSize: CGFloat = 12
    var frameSize: CGFloat = 22
    var disabled: Bool = false
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            PulseIcon(
                symbol: symbol,
                size: iconSize,
                color: hovered ? PulseTheme.Color.text : PulseTheme.Color.muted
            )
            .frame(width: frameSize, height: frameSize)
            .background(
                hovered ? PulseTheme.Color.surfaceHover : Color.clear,
                in: RoundedRectangle(cornerRadius: PulseTheme.Radius.xs, style: .continuous)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1)
        .help(help)
        .onHover { hovered = $0 }
        .animation(PulseTheme.Motion.quick, value: hovered)
    }
}

/// Interactive smooth cubic Bezier Sparkline mirroring the Apple widget reference.
///
/// Draws a crisp monochrome 1.5pt smooth Bezier line with a soft vertical fade gradient,
/// glowing end/hover marker, and dashed hairline hover cursor that previews individual points.
struct SparklineView: View {
    struct Point: Identifiable, Equatable {
        let id: String
        let label: String
        let value: Double
        let formattedValue: String
        let secondaryText: String?
    }

    let points: [Point]
    var onHover: (Point?) -> Void = { _ in }

    @Environment(\.colorScheme) private var colorScheme
    @State private var hoveredIndex: Int?

    private let padX: CGFloat = 4
    private let padY: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            let w = max(proxy.size.width, 1)
            let h = max(proxy.size.height, 1)
            let coords = coordinates(in: CGSize(width: w, height: h))
            let stroke = PulseTheme.Color.sparkStroke
            let isDark = colorScheme == .dark

            ZStack(alignment: .topLeading) {
                if coords.count >= 2 {
                    areaPath(coords, height: h)
                        .fill(
                            LinearGradient(
                                colors: [
                                    stroke.opacity(isDark ? 0.22 : 0.14),
                                    stroke.opacity(0),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    linePath(coords)
                        .stroke(
                            stroke,
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                        )
                }

                if let activeIndex = hoveredIndex ?? (coords.isEmpty ? nil : coords.count - 1),
                   coords.indices.contains(activeIndex) {
                    let pt = coords[activeIndex]
                    if hoveredIndex != nil {
                        Path { p in
                            p.move(to: CGPoint(x: pt.x, y: padY - 2))
                            p.addLine(to: CGPoint(x: pt.x, y: h))
                        }
                        .stroke(
                            stroke.opacity(0.22),
                            style: StrokeStyle(lineWidth: 1, dash: [2, 2])
                        )
                    }

                    let r: CGFloat = hoveredIndex != nil ? 3.2 : 2.3
                    Circle()
                        .fill(PulseTheme.Color.shell)
                        .overlay(Circle().stroke(stroke, lineWidth: 1.75))
                        .frame(width: r * 2, height: r * 2)
                        .position(pt)
                        .animation(PulseTheme.Motion.quick, value: hoveredIndex)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    guard !points.isEmpty else { return }
                    let ratio = min(max(location.x / w, 0), 0.9999)
                    let idx = min(max(Int(ratio * CGFloat(points.count)), 0), points.count - 1)
                    if hoveredIndex != idx {
                        hoveredIndex = idx
                        onHover(points[idx])
                    }
                case .ended:
                    if hoveredIndex != nil {
                        hoveredIndex = nil
                        onHover(nil)
                    }
                }
            }
        }
    }

    private func coordinates(in size: CGSize) -> [CGPoint] {
        guard !points.isEmpty else { return [] }
        let values = points.map(\.value)
        let lo = values.min() ?? 0
        let hi = values.max() ?? 1
        let range = (hi - lo) > 0 ? (hi - lo) : max(hi, 1)
        let usableW = max(size.width - padX * 2, 1)
        let usableH = max(size.height - padY * 2, 1)
        let denom = CGFloat(max(points.count - 1, 1))

        return points.enumerated().map { index, pt in
            let x = padX + (CGFloat(index) / denom) * usableW
            let normalized = (hi - lo) > 0 ? (pt.value - lo) / range : (pt.value > 0 ? 0.5 : 0)
            let y = size.height - padY - CGFloat(normalized) * usableH
            return CGPoint(x: x, y: y)
        }
    }

    private func linePath(_ pts: [CGPoint]) -> Path {
        Path { path in
            guard let first = pts.first else { return }
            path.move(to: first)
            for i in 0..<(pts.count - 1) {
                let p0 = pts[i]
                let p1 = pts[i + 1]
                let cx = (p0.x + p1.x) / 2
                path.addCurve(
                    to: p1,
                    control1: CGPoint(x: cx, y: p0.y),
                    control2: CGPoint(x: cx, y: p1.y)
                )
            }
        }
    }

    private func areaPath(_ pts: [CGPoint], height: CGFloat) -> Path {
        var path = linePath(pts)
        if let last = pts.last, let first = pts.first {
            path.addLine(to: CGPoint(x: last.x, y: height))
            path.addLine(to: CGPoint(x: first.x, y: height))
            path.closeSubpath()
        }
        return path
    }
}

/// Flat distribution bar row used in Token Spend (agent/model shares) — clean,
/// wash-free styling matching `QuotaMeterRow`.
struct BarListRow: View {
    let title: String
    let secondaryValue: String?
    let primaryValue: String
    /// Relative fill ratio in `0...1`.
    let fraction: Double
    let tint: Color
    var trailingAlert: Bool = false

    var body: some View {
        let clamped = min(max(fraction, 0), 1)
        let barColor: Color = trailingAlert ? PulseTheme.Color.roseBar : tint

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(tint)
                    .frame(width: 6, height: 6)

                Text(verbatim: title)
                    .font(PulseTheme.Font.bodyMedium)
                    .foregroundStyle(PulseTheme.Color.text)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 8)

                if let secondaryValue, !secondaryValue.isEmpty {
                    Text(verbatim: secondaryValue)
                        .font(PulseTheme.Font.micro)
                        .monospacedDigit()
                        .foregroundStyle(PulseTheme.Color.muted)
                        .lineLimit(1)
                }

                Text(verbatim: primaryValue)
                    .font(PulseTheme.Font.bodySemibold)
                    .monospacedDigit()
                    .foregroundStyle(trailingAlert ? PulseTheme.Color.roseText : PulseTheme.Color.text)
                    .frame(minWidth: 44, alignment: .trailing)
                    .lineLimit(1)
            }

            GeometryReader { proxy in
                let fillWidth = clamped > 0 ? max(proxy.size.width * clamped, 4) : 0
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(PulseTheme.Color.track)
                    Capsule(style: .continuous)
                        .fill(barColor)
                        .frame(width: fillWidth)
                }
            }
            .frame(height: 6)
        }
        .padding(.vertical, 6)
        .contentShape(.rect)
    }
}

/// Single unified quota progress row shared identically across Menu Bar Overview,
/// Menu Bar Account Detail, and Settings → Current usage.
struct QuotaMeterRow: View {
    let title: String
    let subtitle: String?
    let valueText: String
    let window: UsageWindow?
    let showsRemaining: Bool
    let warningAt: Double
    let barStyle: UsageBarStyle
    var accountIcon: AccountKey? = nil

    private var isSpent: Bool { UsageTint.isSpent(window) }

    private var valueColor: Color {
        guard let window else { return PulseTheme.Color.muted }
        if isSpent || window.usedFraction >= warningAt { return PulseTheme.Color.roseText }
        if window.usedFraction >= UsageTint.cautionThreshold { return PulseTheme.Color.amberText }
        return PulseTheme.Color.text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if let accountIcon {
                    LobeIconView(account: accountIcon, size: 12)
                        .foregroundStyle(PulseTheme.Color.text)
                        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 3.5 }
                }

                Text(verbatim: title)
                    .font(PulseTheme.Font.bodyMedium)
                    .foregroundStyle(PulseTheme.Color.text)
                    .lineLimit(1)

                Spacer(minLength: 8)

                if let subtitle, !subtitle.isEmpty {
                    Text(verbatim: subtitle)
                        .font(PulseTheme.Font.micro)
                        .foregroundStyle(PulseTheme.Color.muted)
                        .lineLimit(1)
                }

                Text(verbatim: valueText)
                    .font(PulseTheme.Font.bodySemibold)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(valueColor)
                    .lineLimit(1)
            }

            if let window {
                UsageBar(
                    fraction: showsRemaining && !isSpent ? window.remainingFraction : window.usedFraction,
                    accent: window.tint(warningAt: warningAt),
                    track: PulseTheme.Color.track,
                    style: barStyle
                )
                .frame(height: barStyle == .segmented ? UsageBar.regularSegmentedHeight : UsageBar.regularContinuousHeight)
            } else {
                Capsule(style: .continuous)
                    .fill(PulseTheme.Color.track)
                    .frame(height: barStyle == .segmented ? UsageBar.regularSegmentedHeight : UsageBar.regularContinuousHeight)
                    .opacity(0.45)
            }
        }
        .padding(.vertical, 6)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue([valueText, subtitle].compactMap { $0 }.joined(separator: ". "))
    }
}

extension AppAppearance {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

extension View {
    /// Flat unified-background section container with hairline top/bottom dividers.
    func pulseCard() -> some View {
        overlay(alignment: .top) {
            Rectangle()
                .fill(PulseTheme.Color.divider)
                .frame(height: 1)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(PulseTheme.Color.divider)
                .frame(height: 1)
                .allowsHitTesting(false)
        }
    }
}
