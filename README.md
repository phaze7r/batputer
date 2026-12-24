# BatPuter v4.0 — Wayne Tech Tactical Productivity HUD

[![Omarchy Plugin](https://img.shields.io/badge/Omarchy-Plugin-00d2ff.svg)](https://omarchyplugins.com/plugin.html?id=batputer)
[![Release](https://img.shields.io/badge/Release-v4.0.0-brightgreen.svg)](https://github.com/phaze7r/batputer/releases)
[![Platform](https://img.shields.io/badge/Platform-Linux%20%7C%20Wayland%20%7C%20Hyprland-blueviolet.svg)](https://omarchy.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

> *"The Batcomputer is online, Master Wayne."*  
> **BatPuter** is a Gotham-themed tactical productivity HUD for the [Omarchy](https://omarchy.org) desktop shell. It pairs a vector-drawn Dark Knight Batarang chronometer with target-locked case files, an interactive offline **Alfred Tactical AI Console**, live system telemetry, forensic notes with autosave, multi-language `i18n`, and one-click standup debrief export.

<p align="center">
  <img src="assets/black_Preview_v4.png" alt="BatPuter v4.0 Dark Theme" width="48%">
  <img src="assets/white_Preview_v4.png" alt="BatPuter v4.0 Light Theme" width="48%">
</p>

### Bar Widget States
<p align="center">
  <img src="assets/ss_v4_bar_idle.png" alt="Idle Bar Widget" width="24%">
  &nbsp;&nbsp;
  <img src="assets/ss_v4_bar_patrol.png" alt="Active Patrol with Countdown" width="32%">
  &nbsp;&nbsp;
  <img src="assets/ss_v4_bar_signal.png" alt="Bat-Signal Halo Active" width="24%">
</p>

---

## Table of Contents

- [Interface Gallery](#interface-gallery)
- [What's New in v4.0](#whats-new-in-v40)
- [Key Features](#key-features)
- [Ask Alfred Console Commands](#ask-alfred-console-commands)
- [Controls & Keybindings](#controls--keybindings)
- [Installation & Updates](#installation--updates)
- [IPC & Scripting Commands](#ipc--scripting-commands)
- [Localization (i18n)](#localization-i18n)
- [Security & Dependencies](#security--dependencies)
- [Architecture & Files](#architecture--files)
- [Uninstallation](#uninstallation)
- [License](#license)

---

## Interface Gallery

<p align="center">
  <img src="assets/ss_v4_cases_tab.png" alt="Case Files Tab with Filter Pills and Target Lock" width="48%">
  <img src="assets/ss_v4_notes_tab.png" alt="Forensic Notes Tab" width="48%">
</p>
<p align="center">
  <img src="assets/ss_v4_alfred_tab.png" alt="Interactive Alfred Tactical AI Console" width="48%">
  <img src="assets/ss_v4_dashboard_tab.png" alt="Mission Dashboard & System Controls" width="48%">
</p>

---

## What's New in v4.0

- **Target-Locked Active Objectives:** Pin any active case (`◈` / `◎`) directly onto the **Patrol** chronometer, or let BatPuter auto-select your highest-threat dossier (`OMEGA > ALPHA > BETA > GAMMA`), complete with a one-click `✓ Done` action and live bar tooltip integration.
- **Interactive Alfred Tactical AI Console:** Upgraded the Alfred tab into a command console with instant offline tactical deductions (`sitrep`, `next`, `plan`, `vitals`, `case: <task>`, `note: <entry>`), quick action chips, persistent preference toggles (**Auto Check-ins**, **Audio Chimes**, **Bar Timer**), and **Copy Brief & Launch Agent** (streams your tactical brief via `wl-copy` stdin and launches `omarchy agent` with zero private data in `argv`).
- **Live Bar Countdown Pill:** Optional compact countdown readout (`24:44`) next to the cowl icon and radial progress ring while a patrol sprint is running (toggleable in Alfred tab, `shell.json`, or IPC).
- **Case Filters & Empty States:** Filter Case Files by `All`, `Active`, or `Resolved` with live localized counters.
- **Omarchy Marketplace & Shell Compliance Overhaul:**
  - Switched all color bindings to `Commons.Color.*` (zero `QColor` errors in `omarchy agent look plugin`).
  - Added full `i18n/en.json` catalog via `Commons.Translations` and `Commons.I18n.formatNumber(...)`.
  - Respects `omarchy toggle animations` via `Style.duration(...)` across every animation in `BatmanMaskIcon.qml` and `HudContent.qml`.
  - Eliminated idle 1Hz polling: `patrolTimer` runs only while counting down, and `checkInTimer` ticks once per minute only when check-ins are enabled.
  - Replaced hardcoded plugin paths with relative `Qt.resolvedUrl(...)` resolution.
  - Added `Storage.neutralizeMarkup(...)` defense-in-depth on every dynamic tooltip and notification sink.
  - Modularized the HUD into `HudContent.qml` with `Alt+1`..`Alt+5` tab switching and `Space` timer toggle.
  - Expanded automated regression tests in `test_bat_read.py` (descriptor bounds, symlink/FIFO rejection, manifest & `i18n`, QML safety invariants, and `Storage.js` runtime tests).

---

## Key Features

- **Dark Knight Batarang Chronometer:** Vector-drawn Batarang silhouette whose perimeter sweeps down as patrol or rest sessions elapse, paired with a unified duration dock (`-5m`, `15m`, `25m`, `45m`, `60m`, `+5m`).
- **Target-Locked Case Files:** Threat-classified objectives (`OMEGA`, `ALPHA`, `BETA`, `GAMMA`) with filter pills, target-lock pinning, strike-through completion, and one-click cleanup.
- **Forensic Notes:** 3-category scratchpad (`Daily Log`, `Scratchpad`, `Snippets`) with width-bound wrapping, debounced autosave, live character count, and `Promote to Case`.
- **Live Batcave Telemetry:** Real-time CPU load (`/proc/loadavg`), RAM usage (`/proc/meminfo`), root disk utilization (`df -h /`), and network throughput (`/proc/net/dev`).
- **Standup Debrief Export:** Clean Markdown debrief including active target lock, resolved/active dossiers, patrol totals, and Daily Log summary copied securely via `wl-copy` stdin.
- **Theme-Adaptive Cowl & Bat-Signal Beacon:** Pure white/black cowl adapts automatically to dark and light themes; Bat-Signal mode activates a pulsing golden searchlight halo on the bar.

---

## Ask Alfred Console Commands

Run any command in the **Alfred** tab (or click the quick chips):

| Input | Action |
| :--- | :--- |
| `sitrep` / `status` / `report` | Summarizes rank, active/resolved counts, high-threat count, focus time, streak, and timer state. |
| `next` / `focus` / `target` | Selects the top unresolved objective and engages Target Lock on the Patrol chronometer. |
| `plan` / `sprint` | Builds a prioritized 25m patrol sequence for up to your top 4 active cases. |
| `vitals` / `telemetry` | Reports live CPU, RAM, Disk, and Network rates with headroom guidance. |
| `case: <title>` | Immediately creates a new `ALPHA` dossier in Case Files. |
| `note: <entry>` | Appends a bulleted line directly to your **Daily Log**. |
| **Copy Brief & Launch Agent** | Copies the full tactical brief to clipboard (`wl-copy` stdin) and runs `omarchy agent`. |

---

## Controls & Keybindings

| Action | Shortcut / Control |
| :--- | :--- |
| **Toggle BatPuter HUD** | Left-Click Bar Icon / Omarchy Bar Slot shortcut (`SUPER + CTRL + 1..9`) |
| **Start / Pause Patrol** | Right-Click Bar Icon (or `Space` while on Patrol tab) |
| **Reset Patrol Timer** | Middle-Click Bar Icon |
| **Switch HUD Tabs** | `Alt + 1` .. `Alt + 5` (when not typing in a text field) |
| **Lock / Unlock Objective** | Click `◎` / `◈` on any active case in Case Files |

Optional custom Hyprland binding (`~/.config/hypr/hyprland.conf`):
```ini
bind = SUPER, B, exec, omarchy-shell batputer toggle
```

---

## Installation & Updates

Install from the Omarchy Plugin Manager:
```bash
omarchy plugin add https://github.com/phaze7r/batputer.git --enable
```

Update an existing install:
```bash
omarchy plugin update batputer
```

Optional `shell.json` defaults supported by `manifest.json`:
```json
{
  "focusDuration": 25,
  "breakDuration": 5,
  "checkInIntervalMinutes": 30,
  "enableCheckIns": true,
  "soundAlerts": true,
  "showBarCountdown": true
}
```

---

## IPC & Scripting Commands

```bash
omarchy-shell batputer toggle           # Open / close HUD
omarchy-shell batputer startFocus       # Start patrol timer
omarchy-shell batputer pauseFocus       # Pause patrol timer
omarchy-shell batputer resetFocus       # Reset patrol timer
omarchy-shell batputer toggleSignal     # Toggle Bat-Signal halo
omarchy-shell batputer toggleCountdown  # Show / hide live bar countdown pill
omarchy-shell batputer toggleCheckIns   # Enable / pause periodic Alfred check-ins
omarchy-shell batputer checkIn          # Trigger immediate Alfred briefing
```

---

## Localization (`i18n`)

BatPuter reads UI strings from [`i18n/en.json`](i18n/en.json) via `Commons.Translations`, updating live when you change **Setup > Region > Language** without restarting the shell. To contribute a translation, add `i18n/<code>.json` matching an Omarchy locale code (e.g., `da.json`, `pt-BR.json`, `es.json`) with the keys from `en.json`.

---

## Security & Dependencies

- **Bounded Descriptor Reads (`bat_read.py`):** All state files (`~/.config/omarchy/batputer/{config,agenda,notes}.json`) are opened with `O_RDONLY | O_NOFOLLOW | O_NONBLOCK`, verified with `stat.S_ISREG(fstat(fd).st_mode)`, and strictly byte-capped (`os.read(fd, cap + 1)`) before parsing.
- **Atomic Native Writes:** State updates use write-only Quickshell `FileView` elements (`preload: false`, `watchChanges: false`, `atomicWrites: true`).
- **No Private Data in `argv`:** Debrief exports and agent briefs stream exclusively through `wl-copy` stdin; `omarchy agent` is launched with zero prompt arguments.
- **PlainText & Markup Defense:** Every `Text` element uses `Text.PlainText`, `TextArea` uses `TextEdit.PlainText`, and all dynamic strings passed into tooltips or desktop notifications pass through `Storage.neutralizeMarkup(...)`.
- **External Dependencies:** `python3`, `wl-copy` (`wl-clipboard`), `df`, and optional audio player (`pw-play`, `paplay`, or `aplay`) for completion chimes.

Run the automated test & verification suite:
```bash
python3 test_bat_read.py
omarchy plugin validate .
omarchy agent look plugin .
```

---

## Architecture & Files

```
batputer/
├── manifest.json         # Omarchy Plugin Manifest (v4.0.0)
├── BarWidget.qml         # Bar widget, idle-safe timers, countdown pill, IPC
├── Panel.qml             # Controller, bounded I/O, Alfred actions, KeyboardPanel host
├── HudContent.qml        # Modular 5-tab HUD UI (Patrol, Cases, Notes, Alfred, Dashboard)
├── BatmanMaskIcon.qml    # Theme-aware cowl icon respecting Style.duration()
├── Storage.js            # Sanitizers, markup neutralization, Alfred engine, debrief builder
├── bat_read.py           # Bounded, O_NOFOLLOW, non-blocking regular-file reader
├── test_bat_read.py      # Descriptor, manifest/i18n, QML invariant, and JS runtime tests
├── i18n/
│   └── en.json           # English translation catalog with CLDR plurals
├── preview.png           # Marketplace hero preview (Dark theme)
├── CHANGELOG.md          # Release history
├── LICENSE               # MIT License
├── README.md             # Documentation & showcase
└── assets/
    ├── batarang.svg      # Vector Dark Knight Batarang blueprint
    ├── bat_finish.wav    # Wayne Tech completion chime
    ├── batman_*.png/svg  # Theme-adaptive cowl assets
    ├── black_Preview_v4.png
    ├── white_Preview_v4.png
    ├── ss_v4_bar_*.png   # Idle, patrol countdown, and Bat-Signal bar states
    └── ss_v4_*_tab.png   # Cases, Notes, Alfred, and Dashboard screenshots
```

---

## Uninstallation

```bash
omarchy plugin remove batputer
rm -rf ~/.config/omarchy/batputer
omarchy restart shell
```

---

## License

Distributed under the [MIT License](LICENSE). Built for the [Omarchy](https://omarchy.org) desktop ecosystem.
