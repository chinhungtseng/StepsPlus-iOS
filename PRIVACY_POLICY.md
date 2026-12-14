# GaitFit Privacy Policy

**Effective Date:** December 13, 2026

GaitFit is designed from the ground up with privacy first. Your health and activity data belongs solely to you and never leaves your device.

---

## 1. Data We Collect

**We do not collect, transmit, store, or share any personal data or HealthKit data on external servers.**

- **No accounts or sign-in required.**
- **No cloud servers or remote databases.**
- **No analytics, telemetry, crash-reporting, or advertising SDKs.**
- **Zero network requests** — GaitFit operates 100% offline on your iPhone.

---

## 2. Apple Health (HealthKit) Data

With your explicit permission, GaitFit accesses **Step Count** (`HKQuantityTypeIdentifier.stepCount`) in Apple Health strictly for the following on-device features:

- **Reading Step Count:** Displays your daily totals, activity charts, and source breakdowns (e.g., iPhone, Apple Watch, GaitFit) and enforces your configured daily safety limits.
- **Writing Step Count:** Saves manual and timed walking step entries that you explicitly initiate via the app, Home Screen Quick Actions, Shortcuts, or Home Screen Widget.
- **Deleting Step Count:** Removes only step entries created by GaitFit (`HKSource.default()`) when you use **Settings → Erase GaitFit Steps** or deduct entries. Entries recorded by your iPhone, Apple Watch, or other apps are never modified or deleted.

In full compliance with Apple's HealthKit guidelines:

- HealthKit data is **never shared with third parties**.
- HealthKit data is **never sold or transferred to data brokers**.
- HealthKit data is **never used for advertising, marketing, or use-based data mining**.
- HealthKit data is **never stored in iCloud or external servers** by GaitFit.

---

## 3. Local App Storage (`UserDefaults`)

GaitFit stores only your non-sensitive app preferences locally on your device using iOS `UserDefaults`, including:

- Appearance theme (Light / Dark) and in-app language preference
- Safety limits (Daily Step Limit, Single Entry Limit, warning thresholds)
- Custom Quick Step and Auto Walk presets
- Active Auto Walk timer checkpoint (so an interrupted timer can resume cleanly)

This data stays strictly inside your app's local sandbox and is deleted automatically if you uninstall GaitFit.

---

## 4. Your Controls & Data Deletion

- **Erase GaitFit Entries:** Open **Settings → Erase GaitFit Steps** to permanently remove GaitFit-created step samples for any single day or date range.
- **Manage Health Permissions:** Revoke or modify GaitFit's Health permissions at any time in **iOS Settings → Health → Data Access & Devices → GaitFit**.
- **Delete Local Preferences:** Uninstalling GaitFit removes all locally stored presets and preferences immediately.

---

## 5. Children's Privacy

GaitFit does not collect personal information from anyone, including children under 13.

---

## 6. Changes to This Policy

If this policy is ever updated, the revised version and effective date will be published at this URL and inside the app under **Settings → About → Privacy Policy**.

---

## 7. Contact

If you have questions about this Privacy Policy, please open an issue on the project repository:
https://github.com/chinhungtseng/StepsPlus-iOS/issues
