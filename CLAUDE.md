# CLAUDE.md

Kota is a minimalist macOS menu bar usage monitor (macOS 14+, Swift 6.0, macOS 26 SDK for release builds). It reads quota and local Token spend directly on the user's Mac with no backend or Kota account.

- **Bundle ID:** `dev.kota.meter`
- **Upstream reference repo:** `/Users/sun/dev/Pulse` (read-only reference for provider API updates)
- **Design spec:** [DESIGN.md](DESIGN.md)

## Source Layout

- `Sources/Kota/App` — AppKit entry point, menu bar status item, 304pt popover (`MenuDashboard`), settings store, localization, SF Symbols wrapper (`PulseIcon`).
- `Sources/Kota/Panel` — Design tokens (`PulseTheme`), semantic usage tinting (`UsageTint`), progress bars (`UsageBar`), brand marks (`LobeIconView`), account usage cards.
- `Sources/Kota/Settings` — Flat hairline-divided Settings window (`SettingsView`, `SettingsSidebar`, `GeneralPane`, `TokenSpendPane`, `AccountPane`).
- `Sources/Kota/Providers` — Core providers: Claude Code, Codex, Antigravity, Gemini, Copilot, Cursor.
- `Sources/Kota/Usage` — Store, cache, ledger, token spend scanning, `MenuSpendGlance`.
- `Sources/Kota/Auth` — Credentials, login, keychain helpers.
- `Sources/CZstd` — Bundled zstd 1.5.7 decoder for Codex archived rollouts.

## Commands

```bash
swift build
./Scripts/bundle.sh --native   # build.noindex/Kota.app (host arch)
./Scripts/bundle.sh            # universal release bundle
./Scripts/check-localization.sh
```

`xcode-select` must point to Xcode (not CommandLineTools) for SwiftUI macro/preview support.

## Core Rules

1. **Localization:** Always use `String.localized(_:)` / `Text(localized:)`. No implicit `Text("...")`. Interpolate `String`, not `Int` (`%@` vs `%lld`). Keep `en.lproj` and `zh-Hans.lproj` in sync and run `./Scripts/check-localization.sh`.
2. **Design consistency:** Use `PulseTheme` tokens (`Color`, `Radius`, `Motion`, `Brand`) and shared components (`PulseSectionHeader`, `SettingsRowDivider`, `QuotaMeterRow`, `StatusPill`, `PulseButtonStyle`). See [DESIGN.md](DESIGN.md).
3. **Never fabricate percentages:** Show "No reading" / `"—"` when a provider does not report a figure.
4. **No disk/system calls in SwiftUI `body`:** Load async in `.task` and cache in `@State` or models.
5. **User-facing brand name:** Always **Kota** (never Pulse).
