# GaitFit

A lightweight, native iOS utility for simulating and managing Apple Health step data. Built with Swift 6, SwiftUI, HealthKit, ActivityKit, and App Intents.

Originally developed as a testing tool for location-based apps and a companion utility for Adventure Sync games (such as Pikmin Bloom), **GaitFit** lets you safely inject, deduct, and simulate gradual walking data directly on your device — wrapped in a Swiss Minimalist Pure White Light Mode (default) and Obsidian Glass Dark Mode UI with bespoke Light, Dark, and Tinted app icons.

---

## Screenshots

### Quick Inject (Light & Dark Themes)
Instantly add or safely deduct app-logged steps with live daily ceiling tracking, customizable Quick Presets (add, edit, delete, or reset), custom amounts, and Shortcuts / Siri / Control Center integration via App Intents.

<p align="center">
  <img src="images/quick-light.png" width="250" alt="Quick Inject - Light Theme">
  <img src="images/quick-dark.png" width="250" alt="Quick Inject - Dark Theme">
</p>

### Auto Walk & Presets
Simulate gradual background movement over time with a precision 48-tick chronograph dial, wall-clock drift-free timing, session state restoration, inline **Humanize Pace** toggle, and customizable presets (seeded with **Stroll**, **Brisk**, **Jog**, and **Pikmin** — add, edit, or delete your own).

<p align="center">
  <img src="images/auto-walk-light.png" width="250" alt="Auto Walk - Light Theme">
  <img src="images/auto-walk-dark.png" width="250" alt="Auto Walk - Dark Theme">
</p>

### Daily Statistics & Settings
View Apple Health's deduplicated daily total alongside interactive **Swift Charts** (**Hours**, **60 Min**, and **7 Days** stacked bar charts categorized by data source with interactive filter pills and tap/scrub breakdown, plus a **Cumulative Today** area curve), distance/energy/active-hour insights, and color-matched per-source breakdowns with pull-to-refresh. Configure Light/Dark appearance, language (**English / 繁體中文 / 日本語 / 한국어**), custom daily & single-injection limits, approach warnings, and Live Activity refresh intervals.

<p align="center">
  <img src="images/stats-light.png" width="250" alt="Daily Statistics">
  <img src="images/configs-light.png" width="250" alt="Settings - Light Theme">
  <img src="images/configs-dark.png" width="250" alt="Settings - Dark Theme">
</p>

---

## Core Features

* **Adaptive Light & Dark Design & Multi-Language UI:** Pure white minimalist Light Theme by default with a one-tap switch (in both the header and **Settings > Appearance & Language**) to a high-contrast obsidian glass Dark Theme, bespoke Light/Dark/Tinted app icons, and a live dropdown language switcher supporting **English (default)**, **繁體中文**, **日本語**, and **한국어** without restarting the app.
* **Custom Past Date & Time Injection:** Defaulting to **Now**, tap the inline **`When: Now`** pill on the **Quick** tab to pick any past date and time, choose **Instant** or **Natural Walk** (realistic ~5-minute chunked spread), enforce per-day Daily Step Limits against the chosen day, and auto-reset back to **Now** after adding.
* **Drift-Free Background Execution:** Wall-clock monotonic timer (`AutoWalkManager`) paired with a cached, standards-compliant 1-second silent PCM WAV audio engine (with `AVAudioSession` interruption recovery) keeps Auto Walk accurate even while the screen is locked.
* **Live Activities & Dynamic Island:** Adaptive Light/Dark Lock Screen and Dynamic Island widget (`GaitFitLiveActivity`) with OS-driven native countdown timers (`Text(timerInterval:countsDown:)`), circular completion gauges, and user-configurable step sync intervals (1–60s) with `NSSupportsLiveActivitiesFrequentUpdates` enabled.
* **Humanized Pace:** Optional ±15% randomized variance per 10-second batch to mimic natural movement while reconciling to the exact target total. Can be toggled live mid-walk.
* **Exact Deduction & Date/Period History Erase:** Deduct exact recent GaitFit steps (preserving excess remainders), or open **Settings > Data Management > Erase GaitFit Steps** (also accessible from **Stats > Data Sources**) to preview and permanently delete GaitFit-created steps for any selected day or custom date/time period — while keeping iPhone and Apple Watch records completely untouched.
* **Safety Safeguards & Input Hardening:** Adjustable single-injection cap (default 50,000, configurable 1,000–500,000 from Quick or Settings), strict `StepInputValidator` checks (rejecting `NaN`, infinity, negative values, and overflow), SQLite-aggregated `HKStatisticsQuery` daily maximum enforcement (with locked-screen fallback caching), bounds-clamped settings, and customizable approach warnings (50–95%).
* **Deduplicated Daily Statistics & Interactive Charts:** Displays Apple Health's exact deduplicated daily step total, estimated distance/energy/active hours, interactive Swift Charts (**Hours**, **60 Min** in 5-minute buckets, and **7 Days** with daily limit reference line) stacked & categorized by data source with interactive source filter chips, a **Cumulative Today** pace curve, and color-matched per-source breakdowns with pull-to-refresh.
* **Home Screen Quick Actions & Interactive Widget:**
  * **Interactive Home Screen Widget (`Quick Steps`):** Add Small or Medium widgets showing live daily steps with one-tap **`+100`**, **`+1,000`**, and **`+10,000`** interactive `AppIntent` buttons (`openAppWhenRun = false`) that inject directly into Apple Health **without opening the app**, plus an **Auto Walk** shortcut pill.
  * **Home Screen Quick Actions:** Long-press the GaitFit app icon for **`Add 100 Steps`**, **`Add 1,000 Steps`**, **`Add 10,000 Steps`** (direct safeguarded injection with toast feedback, no tab jump), or **`Auto Walk`** — dynamically localized across all 4 supported languages.
* **App Intents & Shortcuts:** Native `QuickInjectIntent` ("Inject steps in GaitFit") with confirmation prompts and full safeguard enforcement for Siri, Shortcuts, Control Center, and the Action Button.
* **Zero Third-Party Dependencies & Privacy-Safe Logging:** 100% native Apple frameworks, Swift 6 strict concurrency, and `OSLog` structured logging with zero unredacted `print()` output.

---

## Project Structure

```text
.
├── GaitFit.xcodeproj/            # Xcode project (GaitFit, GaitFitWidget, GaitFitTests, GaitFitUITests)
├── GaitFit/
│   ├── App/                      # GaitFitApp, GaitFitAppDelegate, NotificationDelegate
│   ├── Core/                     # HealthStepStore, StepManager, StepAnalytics, StepBackdateSpread, StepEraseRange, StepInputValidator, HomeQuickAction, AppSettings, AppLanguage, L10n, QuickPresetStore, WalkPresetStore, BackgroundAudioManager
│   ├── Features/                 # Quick, AutoWalk, Stats, Settings, Root
│   ├── Intents/                  # GaitFitIntents (App Intents & Shortcuts)
│   ├── Shared/                   # WalkAttributes, QuickStepsWidgetSupport (shared with GaitFitWidget)
│   ├── Theme/                    # AppTheme & Swiss Minimalist components
│   └── Resources/                # Assets.xcassets (Light/Dark/Tinted AppIcon), Info.plist, GaitFit.entitlements
├── GaitFitWidget/                # GaitFitWidgetBundle, GaitFitQuickStepsWidget, GaitFitLiveActivity, GaitFitWidget.entitlements
├── GaitFitTests/                 # 20 unit tests (validation, HealthKit logic, AutoWalk, WAV format)
├── GaitFitUITests/               # End-to-end XCUITest regression suite
├── scripts/
│   ├── presubmit.sh              # Strict swift-format lint, security audit, unit & UI tests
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

# Fast check: strict swift-format lint + security/plist static audit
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
3. Select the **GaitFit** and **GaitFitWidget** targets, go to **Signing & Capabilities**, enable **Automatically manage signing**, and select your Apple ID from the **Team** dropdown.
4. Ensure the active scheme in Xcode's toolbar is set to **GaitFit** (not `GaitFitWidget`).
5. Connect your iPhone to your Mac and enable **Settings > Privacy & Security > Developer Mode** (requires a restart).
6. Select your iPhone as the run destination in Xcode and click **Run**.
7. On your iPhone, go to **Settings > General > VPN & Device Management**, tap your Apple ID, and select **Trust**.

*Note: Free Apple Developer accounts require re-signing the app via Xcode every 7 days. Your Apple Health data and permissions remain intact.*

---

## License

This project is open-source and available under the MIT License. It is intended for educational purposes, software testing, and personal utility.
