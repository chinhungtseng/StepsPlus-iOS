import SwiftUI

struct ConfigsView: View {
    @AppStorage(AppSettingsKey.isDarkMode) private var isDarkMode = false
    @AppStorage(AppSettingsKey.enableDailyLimit) private var enableDailyLimit = true
    @AppStorage(AppSettingsKey.dailyStepLimit) private var dailyStepLimit = AppSettingsBounds.defaultDailyStepLimit
    @AppStorage(AppSettingsKey.enableThresholdAlert) private var enableThresholdAlert = false
    @AppStorage(AppSettingsKey.thresholdPercentage)
    private var thresholdPercentage = AppSettingsBounds.defaultThresholdPercentage
    @AppStorage(AppSettingsKey.humanizeData) private var humanizeData = true
    @AppStorage(AppSettingsKey.enableLiveActivity) private var enableLiveActivity = true
    @AppStorage(AppSettingsKey.liveActivityInterval)
    private var liveActivityInterval = AppSettingsBounds.defaultLiveActivityInterval

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: isDarkMode ? AppTheme.accentSecondary : AppTheme.accent)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Configs")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                        Text("Theme, safeguards, and Live Activity")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                    .padding(.top, 16)

                    // Appearance
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Appearance")

                        VStack(spacing: 12) {
                            Toggle(isOn: $isDarkMode.animation(.easeInOut(duration: 0.25))) {
                                HStack(spacing: 12) {
                                    IconBadge(
                                        systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill",
                                        tint: isDarkMode ? AppTheme.warning : AppTheme.accent
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Dark Theme")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(AppTheme.ink)
                                        Text(
                                            isDarkMode
                                                ? "Obsidian dark surface active"
                                                : "Pure white light theme active"
                                        )
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("configs.darkThemeToggle")
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Safety Safeguards
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Safety Safeguards")

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableDailyLimit.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "shield.checkered", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Daily Maximum")
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("Block injections above your daily cap")
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("configs.dailyLimitToggle")

                            if enableDailyLimit {
                                Divider().overlay(AppTheme.hairline)

                                CleanStepperRow(
                                    title: "Daily Step Limit",
                                    valueText: "\(dailyStepLimit.formatted(.number)) steps",
                                    accentColor: AppTheme.accent,
                                    value: $dailyStepLimit,
                                    range: AppSettingsBounds.dailyStepLimitRange,
                                    step: 1_000,
                                    identifierPrefix: "configs.dailyLimit"
                                )

                                Divider().overlay(AppTheme.hairline)

                                Toggle(isOn: $enableThresholdAlert.animation(.easeInOut(duration: 0.2))) {
                                    HStack(spacing: 12) {
                                        IconBadge(
                                            systemName: "exclamationmark.triangle.fill",
                                            tint: AppTheme.warning
                                        )
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Approach Warning")
                                                .font(.system(size: 15, weight: .semibold))
                                            Text("Alert before reaching your daily limit")
                                                .font(.system(size: 12))
                                                .foregroundStyle(AppTheme.mutedInk)
                                        }
                                    }
                                }
                                .tint(AppTheme.accent)
                                .accessibilityIdentifier("configs.thresholdToggle")

                                if enableThresholdAlert {
                                    Divider().overlay(AppTheme.hairline)

                                    CleanStepperRow(
                                        title: "Warning Threshold",
                                        valueText: "\(thresholdPercentage)% of limit",
                                        accentColor: AppTheme.warning,
                                        value: $thresholdPercentage,
                                        range: AppSettingsBounds.thresholdPercentageRange,
                                        step: 5,
                                        identifierPrefix: "configs.threshold"
                                    )
                                }
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Simulation
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Simulation")

                        VStack(spacing: 12) {
                            Toggle(isOn: $humanizeData) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "waveform.path.ecg", tint: AppTheme.accentSecondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Humanize Pace")
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("Adds ±15% natural batch variance while keeping the exact total")
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("configs.humanizeToggle")
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Live Activity
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Lock Screen & Dynamic Island")

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableLiveActivity.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "sparkles.rectangle.stack.fill", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Live Activity")
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("Track active Auto Walk sessions on the Lock Screen")
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("configs.liveActivityToggle")

                            if enableLiveActivity {
                                Divider().overlay(AppTheme.hairline)

                                CleanStepperRow(
                                    title: "Refresh Interval",
                                    valueText: "Every \(liveActivityInterval)s",
                                    accentColor: AppTheme.accent,
                                    value: $liveActivityInterval,
                                    range: AppSettingsBounds.liveActivityIntervalRange,
                                    step: 1,
                                    identifierPrefix: "configs.liveActivityInterval"
                                )
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // About
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "About")

                        VStack(spacing: 14) {
                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "figure.walk.circle.fill", tint: AppTheme.accent, size: 30)
                                    Text("App")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                Spacer()
                                Text(Bundle.main.appName)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(AppTheme.mutedInk)
                            }

                            Divider().overlay(AppTheme.hairline)

                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "tag.fill", tint: AppTheme.mutedInk, size: 30)
                                    Text("Version")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                Spacer()
                                Text(Bundle.main.appVersion)
                                    .font(.system(size: 15, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.mutedInk)
                                    .accessibilityIdentifier("configs.versionValue")
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .sensoryFeedback(.selection, trigger: dailyStepLimit)
        .sensoryFeedback(.selection, trigger: thresholdPercentage)
        .sensoryFeedback(.selection, trigger: liveActivityInterval)
    }
}
