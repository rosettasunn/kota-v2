# Kota Design System

Kota uses a flat, Apple-native translucent macOS design system defined in [PulseTheme.swift](Sources/Kota/Panel/PulseTheme.swift).

## Surfaces & Hierarchy

- **Appearance:** Locked to dark mode (`NSAppearance(named: .darkAqua)` / `.preferredColorScheme(.dark)`). No light theme or appearance toggle exists.
- **Window & popover backing:** `NativeVisualEffect(material: .popover, blendingMode: .behindWindow, state: .active)`.
- `canvas`, `card`, and `surface` are `.clear`. Visual separation uses 1pt `PulseTheme.Color.divider` (`SettingsRowDivider` / `.pulseCard()`) — no nested card boxes or drop shadows.
- Tooltips (`ChartHoverOverlay`) use `.regularMaterial`, `PulseTheme.Radius.xs` continuous corners, and a 1pt `PulseTheme.Color.border` hairline.

## Color Tokens (`Display-P3`)

- **Text:** `PulseTheme.Color.text`, `textSecondary`, `muted`, `subtle`.
- **Dividers & tracks:** `divider`, `border`, `surfaceBorder`, `borderHover`, `track`.
- **Semantic status & charts:**
  - Healthy / default chart series: `healthyBar` / `sparkStroke` (Emerald `#34D399`).
  - Caution (`>= 50%`): `amberBar` / `amberText` / `amberBg`.
  - Warning (`>= warningThreshold`): `roseBar` / `roseText` / `roseBg`.
  - Exhausted (`isSpent`): `roseDeep`.
  - Info: `infoText` / `infoBg`.
- **Brand accents:** `PulseTheme.Brand` (low-saturation micro-glow dots and distribution bars only; quota bars always convey usage status).

## Radius & Motion

- **Radius** (`style: .continuous` everywhere): `xs = 6`, `sm = 8`, `md = 10`, `lg = 12`, `xl = 16`.
- **Motion** (`cubic-bezier(0.22, 1, 0.36, 1)`): `quick = 0.14s`, `standard = 0.22s`, `easeOut = 0.45s`.

## Icons

- UI icons: `PulseIcon(symbol:)` wrapping native SF Symbols (`PulseSymbol`).
- Service marks: `LobeIconView(account:)` loading bundled monochrome SVG templates cached at 64×64pt.

## Layout & Components

- **Menu bar popover (`MenuDashboard`):** 304pt single-page layout (`horizontalPadding = 12`), slim header, hero spend + sparkline (when local token spend is enabled), compact provider rows.
- **Settings window (`SettingsView`):** `840×610` default (`720×480` min), `HStack` layout with a `212pt` sidebar and max `660pt` centered content column.
- **Reusable primitives:** `PulseSectionHeader` (`11.5pt` medium muted), `StatusPill`, `PulseButtonStyle` (`.primary` / `.secondary`), `PulseIconButton`, `QuotaMeterRow`, `BarListRow`, `SparklineView`, `SettingsGroup`, `SettingsRow`, `SettingsRowDivider`.
- **Typography:** All numeric values use `.monospacedDigit()`.

## Typography & Progress Bars

- **Typography (`PulseTheme.Font`):** All UI text uses semantic tokens on `PulseTheme.Font` (`micro`, `microMedium`, `microSemibold`, `pill`, `pillSemibold`, `pillMono`, `caption`, `captionMono`, `captionSemibold`, `subtitle`, `section`, `body`, `bodyMedium`, `bodySemibold`, `row`, `rowTitle`, `rowSemibold`, `paneTitle`, `metric`, `hero`, `display`). Zero hardcoded `.font(.system(size: ...))` calls remain outside dynamic SF Symbol sizing in `PulseIcon`. All numeric values use `.monospacedDigit()`.
- **Progress bars (`UsageBar`):** Heights are centralized on `UsageBar` (`regularContinuousHeight = 5.5` / `regularSegmentedHeight = 9`, `compactContinuousHeight = 4.5` / `compactSegmentedHeight = 8`).
- **Settings controls:** Row choice pickers uniformly use `.pickerStyle(.menu)` capped at `SettingsLayout.controlWidth` (`180pt`). Segmented controls are reserved for view switching (e.g. `Token activity`, popover spend range).
