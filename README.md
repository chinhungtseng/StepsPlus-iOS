# GaitFit

A lightweight, native iOS utility for simulating, analyzing, and managing Apple Health step data. Built with **Swift 6**, **SwiftUI**, **Swift Charts**, **HealthKit**, **WidgetKit**, **ActivityKit**, and **App Intents** — with zero third-party dependencies.

Originally developed as a testing tool for location-based apps and a companion utility for Adventure Sync games (such as Pikmin Bloom), **GaitFit** lets you safely inject, backdate, deduct, erase, and simulate gradual walking data directly on your device — wrapped in a Swiss Minimalist **Pure White Light Mode** (default) and **Obsidian Glass Dark Mode** UI, with bespoke Light/Dark/Tinted app icons and live **4-language support** (**English**, **繁體中文**, **日本語**, **한국어**).

---

## Feature Highlights

| Area | Key Capabilities |
| :--- | :--- |
| **Quick Inject** | Instant Add / Exact Deduct · Inline **`When: Now`** past date & time picker (**Instant** or **Natural Walk** spread) · Customizable numeric Quick Presets · Inline editable single-injection cap (`Max 50,000`) |
| **Auto Walk** | 48-tick chronograph dial · Drift-free background audio/timer engine · Session state recovery · Live **Humanize Pace** (±15%) · Custom presets (title, duration, pace) · Auto-pause on threshold warning |
| **Stats & Charts** | Apple Health deduplicated daily total · Distance / Energy / Active Hours KPIs · Interactive **Swift Charts** (**Hours**, **60 Min**, **7 Days**) stacked by data source with filter chips · **Cumulative Today** pace curve · Per-source breakdown & quick **Erase** |
| **Settings & Data** | Light / Dark theme · 4-language dropdown (**EN / 繁體中文 / 日本語 / 한국어**) · Custom Daily & Single Injection Limits (`1,000–500,000`) · Approach Warnings (`50–95%`) · **Data Management → Erase GaitFit Steps** by day or period |
| **System Integrations** | **Zero-open Interactive Home Screen Widget** (`+100` / `+1,000` / `+10,000` + `Auto Walk`) · **Home Screen Quick Actions** (localized) · **Live Activities & Dynamic Island** · **Siri / Shortcuts / Control Center** App Intents |

---

## Screenshots

### Quick Inject (Light & Dark Themes)
Add or safely deduct app-logged steps with live daily ceiling tracking, customizable numeric Quick Presets, an inline **`When: Now`** past date & time picker (**Instant** or **Natural Walk** spread with auto-reset), and an inline adjustable Custom Amount cap.

<p align="center">
  <img src="images/quick-light.png" width="250" alt="Quick Inject - Light Theme">
  <img src="images/quick-dark.png" width="250" alt="Quick Inject - Dark Theme">
</p>

### Auto Walk & Presets
Simulate gradual background walking with a precision 48-tick chronograph dial, wall-clock drift-free timing, session restoration, inline **Humanize Pace** toggle, and customizable presets (**Stroll**, **Brisk**, **Jog**, **Pikmin**, or your own).

<p align="center">
  <img src="images/auto-walk-light.png" width="250" alt="Auto Walk - Light Theme">
  <img src="images/auto-walk-dark.png" width="250" alt="Auto Walk - Dark Theme">
</p>

### Daily Statistics & Settings
Inspect Apple Health's deduplicated daily total, interactive source-categorized **Swift Charts** (**Hours**, **60 Min**, **7 Days**, and **Cumulative Today**), and per-source breakdowns with a quick **Erase** button. Configure theme, language, custom limits, Live Activity intervals, and **Data Management > Erase GaitFit Steps** in Settings.

<p align="center">
  <img src="images/stats-light.png" width="250" alt="Daily Statistics">
  <img src="images/configs-light.png" width="250" alt="Settings - Light Theme">
  <img src="images/configs-dark.png" width="250" alt="Settings - Dark Theme">
</p>

---

## Detailed Features

### 1. Quick Inject & Past Date/Time Backfilling
* **Live Today Progress Banner:** Real-time Apple Health daily total with progress bar (transitions to warning/destructive tint at ≥95% of your Daily Limit).
* **Custom Past Date & Time Injection (`When: Now`):**
  * Defaults to **Now** (current date & time) for zero-friction daily taps.
  * Tap **`When: Now`** in Add mode to expand the inline card and pick **any past date and exact time** (future timestamps are blocked in both UI and core validation).
  * Choose **Instant** (single sample at exact time) or **Natural Walk** (deterministic ~5-minute humanized walking chunks reconciled to the exact total and ending at the selected time).
  * **Per-Day Limit & Today Isolation:** Enforces your Daily Step Limit against the **target day's** Apple Health total without inflating Today's counter or Home Screen Widget when backdating.
  * **Auto-Reset to Now (default ON):** Automatically snaps back to **Now** after each backdated injection (toggle off for batch backfilling, or tap **`Now`** anytime to reset).
* **Customizable Numeric Quick Presets:** Add, edit, delete (via Edit mode or long-press context menu), or restore defaults.
* **Custom Amount & Inline Cap Control:** Adjust your Single Injection Limit (`1,000–500,000`, default `50,000`) directly from the Quick tab or Settings.
* **Exact Deduction:** Queries past GaitFit-created HealthKit samples, removes them safely, and re-saves any excess remainder so deducting e.g. 100 steps from a 10,000-step entry leaves 9,900 intact.

### 2. Auto Walk Simulation
* **48-Tick Chronograph Dial:** Real-time countdown, live step counter, and projected target total.
* **Drift-Free Background Execution:** Wall-clock monotonic timer (`AutoWalkManager`) paired with a cached, standards-compliant 1-second silent PCM WAV audio loop (with `AVAudioSession` interruption recovery) keeps background walking accurate even while the screen is locked.
* **Session State Restoration:** Automatically recovers in-progress walks as paused if the app is terminated or relaunched.
* **Inline Humanize Pace:** Optional ±15% randomized variance per 10-second batch to mimic natural movement while reconciling to the exact target total — toggleable live mid-walk.
* **Customizable Auto Walk Presets:** Seeded with **Stroll**, **Brisk**, **Jog**, and **Pikmin** (localized across all 4 languages); add, edit, delete, or restore defaults with custom title, duration, and cadence (spm).
* **Threshold Auto-Pause:** Automatically pauses an active walk and notifies you if adding steps crosses your configured approach warning threshold.

### 3. Daily Statistics & Interactive Swift Charts
* **Hero KPIs:** Displays Apple Health's exact deduplicated daily step total alongside estimated **Distance (km)**, **Energy (kcal)**, and **Active Hours**.
* **Categorized Activity Timeline (`Swift Charts`):**
  * Switch between **Hours** (24 hourly bars), **60 Min** (12 five-minute buckets), and **7 Days** (with daily limit reference line).
  * Bars are **stacked and color-coded by data source** (**GaitFit**, **iPhone**, **Apple Watch**, and other HealthKit sources) with interactive **Source Filter Chips** (`All` or single source) and **tap/scrub inspection callouts**.
* **Cumulative Today Pace Curve (`Swift Charts`):** Smooth area & line progression curve showing cumulative steps throughout today against your daily limit.
* **Per-Source Breakdown & Quick Cleanup:** Ranked source bars with share percentages, pull-to-refresh, and a one-tap **Erase** shortcut button in the **Data Sources** header.

### 4. Data Management — Erase GaitFit Steps
* Accessible from **Settings > Data Management > Erase GaitFit Steps** (primary home) and **Stats > Data Sources > Erase** (quick shortcut).
* **Flexible Time Selection:** One-tap presets (**Today**, **Yesterday**, **Last 7 Days**, **Last 30 Days**), **Single Day** calendar picker, or **Period (From → To)** with an optional **Include Time** toggle for exact hour/minute cleanup.
* **Live Dry-Run Preview:** Automatically scans and shows the exact GaitFit step total and entry count before enabling destructive confirmation.
* **OS-Enforced Source Isolation:** Scoped strictly to `HKQuery.predicateForObjects(from: HKSource.default())` with chunked deletion (500 samples/batch) — **steps recorded by iPhone or Apple Watch are never affected**.

### 5. Interactive Home Screen Widget, Quick Actions, Live Activities & Shortcuts
* **Interactive Home Screen Widget (`Quick Steps`):**
  * Available in **Small** and **Medium** sizes, showing today's live Apple Health step total and adapting to Light, Dark, and Tinted Home Screen themes.
  * Tap **`+100`**, **`+1,000`**, or **`+10,000`** interactive `AppIntent` buttons (`openAppWhenRun = false`) to inject steps **silently in the background without opening GaitFit**, complete with an inline `✓ +1,000` confirmation badge and live timeline reload.
  * Medium widget includes an **`Auto Walk`** deep-link pill (`gaitfit://autowalk`) jumping directly to the Auto Walk tab.
* **Home Screen Quick Actions:** Long-press the GaitFit app icon for **`Add 100 Steps`**, **`Add 1,000 Steps`**, **`Add 10,000 Steps`** (direct safeguarded injection with toast & haptic feedback, no tab jump), or **`Auto Walk`** — dynamically localized across all 4 languages.
* **Live Activities & Dynamic Island (`GaitFitLiveActivity`):** Adaptive Light/Dark Lock Screen banner and Dynamic Island views with OS-driven native countdown timers (`Text(timerInterval:countsDown:)`), circular progress gauges, and configurable sync intervals (1–60s) with `NSSupportsLiveActivitiesFrequentUpdates`.
* **Siri, Shortcuts & Control Center (`App Intents`):** Native `QuickInjectIntent` ("Inject steps in GaitFit") with interactive prompt & confirmation, plus `QuickAddPresetStepsIntent` for one-tap preset automation via Shortcuts, Control Center, and the Action Button.

### 6. Appearance, Localization & Safety
* **Themes & Icons:** Pure White Light Theme (default) and Obsidian Glass Dark Theme with one-tap toggles in headers and Settings, plus bespoke iOS 18 **Light**, **Dark**, and **Tinted** app icons.
* **Live 4-Language Dropdown Switcher:** Switch between **English (default)**, **繁體中文**, **日本語**, and **한국어** instantaneously without restarting — updating every screen, chart label, alert, and Home Screen Quick Action.
* **Safety & Security Hardening:** Adjustable Daily Maximum (`1,000–500,000`), Single Injection Cap (`1,000–500,000`), Approach Warnings (`50–95%`), strict `StepInputValidator` checks (no `NaN`, infinity, negative, future, or overflow values), strict allowlists for shortcut IDs, deep links, and widget presets, `OSLog` privacy-safe logging (zero `print()`), and zero force-casts/force-tries in production code.

---

## Project Structure

```text
.
├── GaitFit.xcodeproj/            # Xcode project (GaitFit, GaitFitWidget, GaitFitTests, GaitFitUITests)
├── GaitFit/
│   ├── App/                      # GaitFitApp, GaitFitAppDelegate, NotificationDelegate
│   ├── Core/                     # HealthStepStore, StepManager, StepAnalytics, StepBackdateSpread,
│   │                             # StepEraseRange, StepInputValidator, HomeQuickAction, AppSettings,
│   │                             # AppLanguage, L10n, QuickPresetStore, WalkPresetStore,
│   │                             # BackgroundAudioManager, Bundle+AppInfo
│   ├── Features/
│   │   ├── Quick/                # QuickInjectView, QuickPresetEditorSheet
│   │   ├── AutoWalk/             # AutoWalkView, AutoWalkManager, ChronographDialView, WalkPresetEditorSheet
│   │   ├── Stats/                # StatsView, StatsChartsSection
│   │   ├── Settings/             # SettingsView, EraseAppStepsSheet
│   │   └── Root/                 # RootTabView
│   ├── Intents/                  # GaitFitIntents (App Intents & Shortcuts)
│   ├── Shared/                   # WalkAttributes, QuickStepsWidgetSupport (shared with GaitFitWidget)
│   ├── Theme/                    # AppTheme, Components (Swiss Minimalist UI)
│   └── Resources/                # Assets.xcassets (Light/Dark/Tinted AppIcon), Info.plist, GaitFit.entitlements
├── GaitFitWidget/                # GaitFitWidgetBundle, GaitFitQuickStepsWidget, GaitFitLiveActivity,
│                                 # Info.plist, GaitFitWidget.entitlements
├── GaitFitTests/                 # 54 unit tests across 11 suites (validation, HealthKit, backdating,
│                                 # erase ranges, analytics, AutoWalk, presets, Quick Actions, L10n, WAV)
├── GaitFitUITests/               # 13 end-to-end XCUITest regression flows
├── scripts/
│   ├── presubmit.sh              # Strict swift-format lint, security/plist/entitlements audit, unit & UI tests
│   └── setup-git-flow.sh         # One-command local Git hooks & toolchain setup
├── docs/DEVELOPMENT_WORKFLOW.md  # Branching model (main/dev/feat/hotfix) & GitHub Rulesets
├── .githooks/                    # pre-commit, commit-msg (Conventional Commits), pre-push
└── .github/
    ├── workflows/                # ci.yml (Lint & Security, Unit Tests, E2E UI Tests) & release.yml
    ├── rulesets/                 # Ready-to-import GitHub branch protection Rulesets (main & dev)
    ├── CODEOWNERS
    └── PULL_REQUEST_TEMPLATE.md
```

---

## Development Workflow, Linting & Testing

GaitFit follows a test-gated **`main` / `dev` / `feat/*` / `fix/*` / `hotfix/*`** workflow. Pull Requests cannot be merged into `main` until **`Lint & Security`**, **`Unit Tests`**, and **`E2E UI Tests`** all pass. See [docs/DEVELOPMENT_WORKFLOW.md](docs/DEVELOPMENT_WORKFLOW.md) for the complete branching, release, and GitHub Rulesets guide.

```bash
# One-time setup: enable local Git hooks (blocks direct main commits/pushes, enforces Conventional Commits)
./scripts/setup-git-flow.sh

# Fast check: strict swift-format lint + security/plist/entitlements static audit
./scripts/presubmit.sh --fast

# Standard presubmit: lint + security audit + unit tests (GaitFitTests)
./scripts/presubmit.sh

# Full regression: lint + security audit + unit tests + E2E UI tests (GaitFitUITests)
./scripts/presubmit.sh --ui-tests
```

---

## Requirements

* **iOS 18.0+**
* **Xcode 16.0+** (Swift 6)
* An active Apple ID (Free or Developer)

---

## Installation (Sideloading)

Because GaitFit reads and writes Apple Health data locally, it must be compiled and deployed to your device via Xcode.

1. Clone the repository:
   ```bash
   git clone https://github.com/chinhungtseng/StepsPlus-iOS.git
   ```
2. Open `GaitFit.xcodeproj` in Xcode.
3. Select both the **GaitFit** and **GaitFitWidget** targets, go to **Signing & Capabilities**, enable **Automatically manage signing**, and select your Apple ID from the **Team** dropdown (both targets include the `com.apple.developer.healthkit` entitlement).
4. Ensure the active scheme in Xcode's toolbar is set to **GaitFit** (not `GaitFitWidget`).
5. Connect your iPhone to your Mac and enable **Settings > Privacy & Security > Developer Mode** (requires a restart).
6. Select your iPhone as the run destination in Xcode and click **Run**.
7. On your iPhone, go to **Settings > General > VPN & Device Management**, tap your Apple ID, and select **Trust**.
8. Open **GaitFit** once to grant Apple Health read/write permissions — after that, you can also add the **Quick Steps** interactive Home Screen Widget (long-press Home Screen → **Edit** → **Add Widget** → **GaitFit**) and use long-press **Home Screen Quick Actions**.

*Note: Free Apple Developer accounts require re-signing the app via Xcode every 7 days. Your Apple Health data and permissions remain intact.*

---

## License

This project is open-source and available under the MIT License. It is intended for educational purposes, software testing, and personal utility.
