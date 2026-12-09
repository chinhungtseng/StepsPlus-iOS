# GaitFit

A lightweight, native iOS utility for simulating and managing Apple Health step data. Built with SwiftUI, HealthKit, ActivityKit, and App Intents.

Originally developed as a testing tool for location-based apps and a companion utility for Adventure Sync games (such as Pikmin Bloom), **GaitFit** lets you safely inject, deduct, and simulate gradual walking data directly on your device — wrapped in a pure white Light Mode (default) and obsidian glass Dark Mode UI.

---

## Screenshots

### Quick Inject (Light & Dark Themes)
Instantly add or safely deduct app-logged steps with live daily ceiling tracking, preset cards, custom inputs, and Shortcuts / Siri / Control Center integration via App Intents.

<p align="center">
  <img src="images/quick-light.png" width="250" alt="Quick Inject - Light Theme">
  <img src="images/quick-dark.png" width="250" alt="Quick Inject - Dark Theme">
</p>

### Auto Walk & Presets
Simulate gradual background movement over time with a precision 48-tick chronograph dial, wall-clock drift-free timing, session state restoration, and built-in presets (**Stroll**, **Brisk**, **Jog**, and **Pikmin** at 110 spm).

<p align="center">
  <img src="images/auto-walk-light.png" width="250" alt="Auto Walk - Light Theme">
  <img src="images/auto-walk-dark.png" width="250" alt="Auto Walk - Dark Theme">
</p>

### Daily Statistics & Configs
View Apple Health's deduplicated daily total alongside per-source breakdowns with pull-to-refresh. Configure Light/Dark appearance, daily step limits, approach warnings, pace humanization, and Live Activity refresh intervals.

<p align="center">
  <img src="images/stats-light.png" width="250" alt="Daily Statistics">
  <img src="images/configs-light.png" width="250" alt="Configs - Light Theme">
  <img src="images/configs-dark.png" width="250" alt="Configs - Dark Theme">
</p>

---

## Core Features

* **Adaptive Light & Dark Design:** Pure white minimalist Light Theme by default with a one-tap switch (in both the header and **Configs > Appearance**) to a high-contrast obsidian glass Dark Theme.
* **Drift-Free Background Execution:** Wall-clock monotonic timer (`AutoWalkManager`) paired with a cached, valid 1-second silent PCM WAV audio engine (with `AVAudioSession` interruption recovery) keeps Auto Walk accurate even while the screen is locked.
* **Live Activities & Dynamic Island:** Real-time Lock Screen and Dynamic Island widget with OS-driven native countdown timers (`Text(timerInterval:countsDown:)`), circular completion gauges, and user-configurable step sync intervals (1–60s) with `NSSupportsLiveActivitiesFrequentUpdates` enabled.
* **Humanized Pace:** Optional ±15% randomized variance per 10-second batch to mimic natural movement while reconciling to the exact target total. Can be toggled live mid-walk.
* **Exact Deduction:** Queries past HealthKit records created by GaitFit, removes them safely, and re-saves any excess remainder so deducting e.g. 100 steps from a 10,000-step entry leaves 9,900 intact.
* **Safety Safeguards:** Built-in 50,000-step single-injection cap, SQLite-aggregated `HKStatisticsQuery` daily maximum enforcement (with locked-screen fallback caching), and customizable approach warnings (50–95%).
* **Deduplicated Daily Statistics:** Displays Apple Health's exact deduplicated daily step total alongside per-source breakdowns (iPhone, Apple Watch, GaitFit) with pull-to-refresh.
* **App Intents & Shortcuts:** Native `QuickInjectIntent` ("Inject steps in GaitFit") with confirmation prompts and full safeguard enforcement for Siri, Shortcuts, Control Center, and the Action Button.
* **Session Restoration & Completion Alerts:** Automatic checkpointing restores interrupted Auto Walk sessions in a safe paused state and fires local completion banners in both foreground and background.

---

## Requirements

* **iOS 18.0+**
* **Xcode 16.0+** (for building and deploying)
* An active Apple ID (Free or Developer)

---

## Installation (Sideloading)

Because GaitFit reads and writes Apple Health data locally, it must be compiled and deployed to your device via Xcode.

1. Clone the repository:
   ```bash
   git clone https://github.com/chinhungtseng/StepsPlus-iOS.git
   ```
2. Open `Step+.xcodeproj` in Xcode.
3. Select the **Step+** and **StepsWidgetExtension** targets, go to **Signing & Capabilities**, enable **Automatically manage signing**, and select your Apple ID from the **Team** dropdown.
4. Connect your iPhone to your Mac.
5. On your iPhone, enable **Settings > Privacy & Security > Developer Mode** (requires a restart).
6. Select your iPhone as the run destination in Xcode and click **Run**.
7. On your iPhone, go to **Settings > General > VPN & Device Management**, tap your Apple ID, and select **Trust**.

*Note: Free Apple Developer accounts require re-signing the app via Xcode every 7 days. Your Apple Health data and permissions remain intact.*

---

## License

This project is open-source and available under the MIT License. It is intended for educational purposes, software testing, and personal utility.
