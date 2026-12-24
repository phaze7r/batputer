# Changelog

All notable changes to **BatPuter** are documented in this file.

## [4.0.0] - 2026-12-25

### Added
- **Target-Locked Active Objectives:** Pin any active case (`◈`/`◎`) onto the Patrol chronometer, or auto-target the highest-priority dossier (`OMEGA > ALPHA > BETA > GAMMA`), with quick `✓ Done` resolution and live bar tooltip display.
- **Interactive Alfred Tactical AI Console:** Offline tactical deduction engine supporting `sitrep`, `next`, `plan`, `vitals`, `case: <task>`, and `note: <entry>`, quick action chips, persistent quick toggles (`Auto Check-ins`, `Audio Chimes`, `Bar Timer`), and **Copy Brief & Launch Agent** (`wl-copy` stdin + `omarchy agent` with zero private data in `argv`).
- **Live Bar Countdown Pill:** Optional compact countdown timer beside the cowl icon during active patrol sessions (`toggleCountdown` IPC and persisted toggle).
- **Case Filters & Empty States:** Filter pills for `All`, `Active`, and `Resolved` with localized counts.
- **Localization (`i18n/en.json`):** Full `Commons.Translations` catalog with CLDR plural rules and `Commons.I18n.formatNumber(...)`.
- **Keyboard Navigation:** `Alt+1`..`Alt+5` tab switching and `Space` timer toggle on the Patrol tab.
- **Modular UI (`HudContent.qml`):** Separated visual HUD layout from `Panel.qml` I/O and state controller.
- **Expanded Tests (`test_bat_read.py`):** Added manifest, `i18n`, QML safety/color/duration invariant checks, and `Storage.js` runtime tests (markup neutralization, backward-compatible config, target lock, and Alfred queries).
- **v4.0 Screenshots & Docs:** Refreshed `preview.png`, dark/light HUD previews, 5-tab gallery, and 3 bar widget state previews.

### Fixed
- Replaced all 129 bare `Color.*` references with `Commons.Color.*` (fixes all `Unable to assign [undefined] to QColor` errors in `omarchy agent look plugin`).
- Wrapped all animations in `Style.duration(...)` and guarded infinite halo/pulse animations so `omarchy toggle animations` is respected.
- Replaced the always-on 1Hz timer with idle-safe `patrolTimer` (runs only while counting down) and `checkInTimer` (60s interval, runs only when check-ins are enabled).
- Replaced hardcoded `~/.config/omarchy/plugins/batputer` paths with relative `Qt.resolvedUrl(...)` resolution.
- Added `Storage.neutralizeMarkup(...)` on all dynamic tooltip and desktop notification sinks.
- Fixed `TextArea` width binding inside `ScrollView` with `ScrollBar.horizontal.policy: ScrollBar.AlwaysOff`.

### Preserved
- Kept plugin ID `"batputer"` for full marketplace listing and `omarchy plugin update` continuity.
- Kept all `bat_read.py` descriptor protections (`O_NOFOLLOW | O_NONBLOCK`, `S_ISREG`, byte caps), write-only `FileView` (`atomicWrites: true`), `PlainText` rendering, and `wl-copy` stdin transport.

## [3.1.0] - 2026-08-31

### Added
- Vector-drawn Dark Knight Batarang chronometer with perimeter sweep progress.
- Unified duration dock (`-5m`, `15m`, `25m`, `45m`, `60m`, `+5m`).
- High-gain synthesized Wayne Tech chime (`bat_finish.wav`) with PipeWire/PulseAudio/ALSA fallback.
- Theme-adaptive notification cowl icons.
- Scrollable forensic notes textarea and debounced autosave.

### Security
- Bounded state reads behind `bat_read.py` (`O_RDONLY | O_NOFOLLOW | O_NONBLOCK`, `fstat` regular-file check, byte caps).
- Migrated writes to native write-only `FileView` (`atomicWrites: true`).
- Enforced `Text.PlainText` rendering and `wl-copy` stdin piping.

## [3.0.0] - 2026-08-26

### Added
- Initial public Batcave v3.0 release with Pomodoro focus engine, Bat-Signal halo, Case Files, 3-tab Forensic Notes, live `/proc` telemetry, Alfred check-in prompts, daily standup debrief export, and detective ranks/streaks.
