import SwiftUI

struct SettingsView: View {
    @Environment(\.appLanguage) private var lang

    @AppStorage(AppSettingsKey.isDarkMode) private var isDarkMode = false
    @AppStorage(AppSettingsKey.appLanguage) private var appLanguageCode = AppLanguage.defaultLanguage.rawValue
    @AppStorage(AppSettingsKey.enableDailyLimit) private var enableDailyLimit = true
    @AppStorage(AppSettingsKey.dailyStepLimit) private var dailyStepLimit = AppSettingsBounds.defaultDailyStepLimit
    @AppStorage(AppSettingsKey.maxSingleInjection)
    private var maxSingleInjection = AppSettingsBounds.defaultMaxSingleInjection
    @AppStorage(AppSettingsKey.enableThresholdAlert) private var enableThresholdAlert = false
    @AppStorage(AppSettingsKey.thresholdPercentage)
    private var thresholdPercentage = AppSettingsBounds.defaultThresholdPercentage
    @AppStorage(AppSettingsKey.enableLiveActivity) private var enableLiveActivity = true
    @AppStorage(AppSettingsKey.liveActivityInterval)
    private var liveActivityInterval = AppSettingsBounds.defaultLiveActivityInterval

    @State private var activeLimitSheet: LimitSheetKind?
    @Namespace private var languageNamespace

    private enum LimitSheetKind: Identifiable {
        case daily
        case single

        var id: Int { hashValue }
    }

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: isDarkMode ? AppTheme.accentSecondary : AppTheme.accent)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lang.t("Settings", zhHant: "設定"))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                            .accessibilityIdentifier("settings.title")
                        Text(
                            lang.t(
                                "Theme, language, safeguards, and Live Activity",
                                zhHant: "外觀、語言、安全防護與即時動態"
                            )
                        )
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.mutedInk)
                    }
                    .padding(.top, 16)

                    // Appearance & Language
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.t("Appearance & Language", zhHant: "外觀與語言"))

                        VStack(spacing: 16) {
                            Toggle(isOn: $isDarkMode.animation(.easeInOut(duration: 0.25))) {
                                HStack(spacing: 12) {
                                    IconBadge(
                                        systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill",
                                        tint: isDarkMode ? AppTheme.warning : AppTheme.accent
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.t("Dark Theme", zhHant: "深色主題"))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(AppTheme.ink)
                                        Text(
                                            isDarkMode
                                                ? lang.t("Obsidian dark surface active", zhHant: "目前已啟用深色曜石介面")
                                                : lang.t("Pure white light theme active", zhHant: "目前已啟用純白淺色介面")
                                        )
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("settings.darkThemeToggle")

                            Divider().overlay(AppTheme.hairline)

                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "globe", tint: AppTheme.accentSecondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.t("Language", zhHant: "顯示語言"))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(AppTheme.ink)
                                        Text(lang.t("Switches immediately without restart", zhHant: "即時切換介面語言，無須重啟"))
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }

                                HStack(spacing: 4) {
                                    ForEach(AppLanguage.allCases) { option in
                                        let isSelected = lang == option
                                        Button {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                                appLanguageCode = option.rawValue
                                            }
                                        } label: {
                                            Text(option.displayName)
                                                .font(.system(size: 13.5, weight: .semibold))
                                                .foregroundStyle(isSelected ? AppTheme.ink : AppTheme.mutedInk)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 9)
                                                .background {
                                                    if isSelected {
                                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                            .fill(AppTheme.surface)
                                                            .shadow(
                                                                color: Color.black.opacity(0.08),
                                                                radius: 6,
                                                                x: 0,
                                                                y: 2
                                                            )
                                                            .overlay(
                                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                                    .strokeBorder(
                                                                        AppTheme.borderLeading,
                                                                        lineWidth: 0.75
                                                                    )
                                                            )
                                                            .matchedGeometryEffect(
                                                                id: "LanguageThumb",
                                                                in: languageNamespace
                                                            )
                                                    }
                                                }
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityIdentifier(
                                            option == .english ? "settings.language.en" : "settings.language.zhHant"
                                        )
                                    }
                                }
                                .padding(4)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(AppTheme.subtleFill)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(AppTheme.border, lineWidth: 1)
                                )
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Safety Safeguards
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.t("Safety Safeguards", zhHant: "安全防護"))

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableDailyLimit.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "shield.checkered", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.t("Daily Maximum", zhHant: "每日步數上限"))
                                            .font(.system(size: 15, weight: .semibold))
                                        Text(lang.t("Block injections above your daily cap", zhHant: "超過每日上限時阻擋寫入"))
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("settings.dailyLimitToggle")

                            if enableDailyLimit {
                                Divider().overlay(AppTheme.hairline)

                                adjustableLimitSection(
                                    title: lang.t("Daily Step Limit", zhHant: "每日上限數值"),
                                    subtitle: lang.t(
                                        "Tap Custom to enter any daily cap (1,000–500,000)",
                                        zhHant: "點擊「自訂」可輸入任意每日上限（1,000–500,000）"
                                    ),
                                    value: $dailyStepLimit,
                                    fullRange: AppSettingsBounds.dailyStepLimitRange,
                                    sliderRange: AppSettingsBounds.dailyStepLimitSliderRange,
                                    step: 1_000,
                                    identifierPrefix: "settings.dailyLimit"
                                ) {
                                    activeLimitSheet = .daily
                                }

                                Divider().overlay(AppTheme.hairline)

                                Toggle(isOn: $enableThresholdAlert.animation(.easeInOut(duration: 0.2))) {
                                    HStack(spacing: 12) {
                                        IconBadge(
                                            systemName: "exclamationmark.triangle.fill",
                                            tint: AppTheme.warning
                                        )
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(lang.t("Approach Warning", zhHant: "接近上限提醒"))
                                                .font(.system(size: 15, weight: .semibold))
                                            Text(
                                                lang.t("Alert before reaching your daily limit", zhHant: "接近每日上限時跳出提示")
                                            )
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                        }
                                    }
                                }
                                .tint(AppTheme.accent)
                                .accessibilityIdentifier("settings.thresholdToggle")

                                if enableThresholdAlert {
                                    Divider().overlay(AppTheme.hairline)

                                    CleanStepperRow(
                                        title: lang.t("Warning Threshold", zhHant: "提醒門檻"),
                                        valueText: lang.t(
                                            "\(thresholdPercentage)% of limit",
                                            zhHant: "上限的 \(thresholdPercentage)%"
                                        ),
                                        accentColor: AppTheme.warning,
                                        value: $thresholdPercentage,
                                        range: AppSettingsBounds.thresholdPercentageRange,
                                        step: 5,
                                        identifierPrefix: "settings.threshold"
                                    )
                                }
                            }

                            Divider().overlay(AppTheme.hairline)

                            adjustableLimitSection(
                                title: lang.t("Single Injection Limit", zhHant: "單次寫入上限"),
                                subtitle: lang.t(
                                    "Maximum steps per Quick Inject or Shortcut (default 50,000)",
                                    zhHant: "快速寫入與捷徑的單次最高步數（預設 50,000）"
                                ),
                                value: $maxSingleInjection,
                                fullRange: AppSettingsBounds.maxSingleInjectionRange,
                                sliderRange: AppSettingsBounds.maxSingleInjectionSliderRange,
                                step: 5_000,
                                identifierPrefix: "settings.singleLimit"
                            ) {
                                activeLimitSheet = .single
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Live Activity
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.t("Lock Screen & Dynamic Island", zhHant: "鎖定畫面與動態島"))

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableLiveActivity.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "sparkles.rectangle.stack.fill", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.t("Live Activity", zhHant: "即時動態"))
                                            .font(.system(size: 15, weight: .semibold))
                                        Text(
                                            lang.t(
                                                "Track active Auto Walk sessions on the Lock Screen",
                                                zhHant: "在鎖定畫面即時追蹤進行中的自動步行"
                                            )
                                        )
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("settings.liveActivityToggle")

                            if enableLiveActivity {
                                Divider().overlay(AppTheme.hairline)

                                CleanStepperRow(
                                    title: lang.t("Refresh Interval", zhHant: "更新頻率"),
                                    valueText: lang.t(
                                        "Every \(liveActivityInterval)s", zhHant: "每 \(liveActivityInterval) 秒"),
                                    accentColor: AppTheme.accent,
                                    value: $liveActivityInterval,
                                    range: AppSettingsBounds.liveActivityIntervalRange,
                                    step: 1,
                                    identifierPrefix: "settings.liveActivityInterval"
                                )
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // About
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.t("About", zhHant: "關於"))

                        VStack(spacing: 14) {
                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "figure.walk.circle.fill", tint: AppTheme.accent, size: 30)
                                    Text(lang.t("App", zhHant: "應用程式"))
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
                                    Text(lang.t("Version", zhHant: "版本"))
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                Spacer()
                                Text(Bundle.main.appVersion)
                                    .font(.system(size: 15, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.mutedInk)
                                    .accessibilityIdentifier("settings.versionValue")
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .sheet(item: $activeLimitSheet) { kind in
            switch kind {
            case .daily:
                CustomStepCapSheet(
                    navigationTitle: lang.t("Daily Step Limit", zhHant: "每日步數上限"),
                    headerLabel: lang.t("Custom Daily Maximum", zhHant: "自訂每日步數上限"),
                    currentLimit: dailyStepLimit,
                    allowedRange: AppSettingsBounds.dailyStepLimitRange,
                    saveButtonTitle: lang.t("Save Daily Limit", zhHant: "儲存每日上限"),
                    identifierPrefix: "settings.dailyLimit"
                ) { updatedLimit in
                    dailyStepLimit = updatedLimit
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            case .single:
                CustomStepCapSheet(
                    navigationTitle: lang.t("Single Injection Limit", zhHant: "單次寫入上限"),
                    headerLabel: lang.t("Custom Single-Injection Cap", zhHant: "自訂單次寫入上限"),
                    currentLimit: maxSingleInjection,
                    allowedRange: AppSettingsBounds.maxSingleInjectionRange,
                    saveButtonTitle: lang.t("Save Injection Limit", zhHant: "儲存單次上限"),
                    identifierPrefix: "settings.singleLimit"
                ) { updatedLimit in
                    maxSingleInjection = updatedLimit
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
        .sensoryFeedback(.selection, trigger: appLanguageCode)
        .sensoryFeedback(.selection, trigger: dailyStepLimit)
        .sensoryFeedback(.selection, trigger: maxSingleInjection)
        .sensoryFeedback(.selection, trigger: thresholdPercentage)
        .sensoryFeedback(.selection, trigger: liveActivityInterval)
    }

    private func adjustableLimitSection(
        title: String,
        subtitle: String,
        value: Binding<Int>,
        fullRange: ClosedRange<Int>,
        sliderRange: ClosedRange<Int>,
        step: Int,
        identifierPrefix: String,
        onEditTap: @escaping () -> Void
    ) -> some View {
        let sliderBinding = Binding<Double>(
            get: {
                Double(min(sliderRange.upperBound, max(sliderRange.lowerBound, value.wrappedValue)))
            },
            set: { newValue in
                let snapped = Int((newValue / Double(step)).rounded()) * step
                value.wrappedValue = min(fullRange.upperBound, max(fullRange.lowerBound, snapped))
            }
        )
        let formattedValue = lang.t(
            "\(value.wrappedValue.formatted(.number)) steps",
            zhHant: "\(value.wrappedValue.formatted(.number)) 步"
        )

        return VStack(spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.ink)

                    HStack(spacing: 8) {
                        Text(formattedValue)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(AppTheme.accent)
                            .accessibilityIdentifier("\(identifierPrefix).value")

                        Button(action: onEditTap) {
                            HStack(spacing: 4) {
                                Image(systemName: "pencil")
                                    .font(.system(size: 10, weight: .bold))
                                Text(lang.t("Custom", zhHant: "自訂"))
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(
                                Capsule()
                                    .fill(AppTheme.accent.opacity(0.11))
                            )
                        }
                        .buttonStyle(ScalePressButtonStyle())
                        .accessibilityLabel(lang.t("Edit custom \(title)", zhHant: "編輯自訂\(title)"))
                        .accessibilityIdentifier("\(identifierPrefix).editButton")
                    }
                }

                Spacer()

                HStack(spacing: 0) {
                    Button {
                        value.wrappedValue = max(fullRange.lowerBound, value.wrappedValue - step)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 44, height: 40)
                            .contentShape(Rectangle())
                            .foregroundStyle(
                                value.wrappedValue > fullRange.lowerBound
                                    ? AppTheme.ink
                                    : AppTheme.mutedInk.opacity(0.35)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(value.wrappedValue <= fullRange.lowerBound)
                    .accessibilityLabel(lang.t("Decrease \(title)", zhHant: "減少\(title)"))
                    .accessibilityIdentifier("\(identifierPrefix).decrement")

                    Rectangle()
                        .fill(AppTheme.hairline)
                        .frame(width: 1, height: 20)

                    Button {
                        value.wrappedValue = min(fullRange.upperBound, value.wrappedValue + step)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 44, height: 40)
                            .contentShape(Rectangle())
                            .foregroundStyle(
                                value.wrappedValue < fullRange.upperBound
                                    ? AppTheme.ink
                                    : AppTheme.mutedInk.opacity(0.35)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(value.wrappedValue >= fullRange.upperBound)
                    .accessibilityLabel(lang.t("Increase \(title)", zhHant: "增加\(title)"))
                    .accessibilityIdentifier("\(identifierPrefix).increment")
                }
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.subtleFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                )
            }

            Slider(
                value: sliderBinding,
                in: Double(sliderRange.lowerBound)...Double(sliderRange.upperBound),
                step: Double(step)
            )
            .tint(AppTheme.accent)
            .accessibilityLabel(title)
            .accessibilityValue(formattedValue)

            HStack {
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(AppTheme.mutedInk)
                Spacer()
            }
        }
    }
}
