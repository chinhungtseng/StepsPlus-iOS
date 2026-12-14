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
    @State private var showEraseStepsSheet = false
    @State private var showPrivacyPolicySheet = false
    @State private var showToast = false
    @State private var toastMessage = ""
    @State private var toastDismissTask: Task<Void, Never>?

    private enum LimitSheetKind: Identifiable {
        case daily
        case single

        var id: Int { hashValue }
    }

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: isDarkMode ? AppTheme.accentSecondary : AppTheme.accent)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lang.str(.settingsTitle))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                            .accessibilityIdentifier("settings.title")
                        Text(lang.str(.settingsSubtitle))
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                    .padding(.top, 16)

                    // Appearance & Language
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.str(.appearanceAndLanguage))

                        VStack(spacing: 16) {
                            Toggle(isOn: $isDarkMode.animation(.easeInOut(duration: 0.25))) {
                                HStack(spacing: 12) {
                                    IconBadge(
                                        systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill",
                                        tint: isDarkMode ? AppTheme.warning : AppTheme.accent
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.str(.darkTheme))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(AppTheme.ink)
                                        Text(
                                            isDarkMode
                                                ? lang.str(.darkThemeActive)
                                                : lang.str(.lightThemeActive)
                                        )
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                            .accessibilityIdentifier("settings.darkThemeToggle")

                            Divider().overlay(AppTheme.hairline)

                            HStack(spacing: 12) {
                                IconBadge(systemName: "globe", tint: AppTheme.accentSecondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lang.str(.language))
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(AppTheme.ink)
                                    Text(lang.str(.languageSubtitle))
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.mutedInk)
                                }

                                Spacer()

                                Menu {
                                    ForEach(AppLanguage.allCases) { option in
                                        Button {
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                appLanguageCode = option.rawValue
                                            }
                                        } label: {
                                            if lang == option {
                                                Label(option.displayName, systemImage: "checkmark")
                                            } else {
                                                Text(option.displayName)
                                            }
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(lang.displayName)
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(AppTheme.ink)
                                            .lineLimit(1)
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .fill(AppTheme.subtleFill)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .strokeBorder(AppTheme.border, lineWidth: 1)
                                    )
                                }
                                .accessibilityIdentifier("settings.language.menu")
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Safety Safeguards
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.str(.safetySafeguards))

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableDailyLimit.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "shield.checkered", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.str(.dailyMaximum))
                                            .font(.system(size: 15, weight: .semibold))
                                        Text(lang.str(.dailyMaximumSubtitle))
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
                                    title: lang.str(.dailyStepLimit),
                                    subtitle: lang.str(.dailyStepLimitSubtitle),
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
                                            Text(lang.str(.approachWarning))
                                                .font(.system(size: 15, weight: .semibold))
                                            Text(lang.str(.approachWarningSubtitle))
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
                                        title: lang.str(.warningThreshold),
                                        valueText: L10n.percentOfLimit(thresholdPercentage, language: lang),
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
                                title: lang.str(.singleInjectionLimit),
                                subtitle: lang.str(.singleLimitSubtitle),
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
                        SectionHeaderLabel(title: lang.str(.lockScreenAndIsland))

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableLiveActivity.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "sparkles.rectangle.stack.fill", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.str(.liveActivity))
                                            .font(.system(size: 15, weight: .semibold))
                                        Text(lang.str(.liveActivitySubtitle))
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
                                    title: lang.str(.refreshInterval),
                                    valueText: L10n.everySeconds(liveActivityInterval, language: lang),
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

                    // Data Management
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.str(.dataManagement))

                        Button {
                            showEraseStepsSheet = true
                        } label: {
                            HStack(spacing: 12) {
                                IconBadge(systemName: "trash.fill", tint: AppTheme.destructive)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lang.str(.eraseAppStepsTitle))
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(AppTheme.ink)
                                    Text(lang.str(.eraseAppStepsSubtitle))
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.mutedInk)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppTheme.mutedInk.opacity(0.7))
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .fancyCard(cornerRadius: 20, padding: 16)
                        .accessibilityIdentifier("settings.eraseStepsButton")
                    }

                    // About
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: lang.str(.about))

                        VStack(spacing: 14) {
                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "figure.walk.circle.fill", tint: AppTheme.accent, size: 30)
                                    Text(lang.str(.appLabel))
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
                                    Text(lang.str(.versionLabel))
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

                            Divider().overlay(AppTheme.hairline)

                            Button {
                                showPrivacyPolicySheet = true
                            } label: {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "lock.shield.fill", tint: AppTheme.accent, size: 30)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lang.str(.privacyPolicy))
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundStyle(AppTheme.ink)
                                        Text(lang.str(.privacyPolicySubtitle))
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(AppTheme.mutedInk.opacity(0.7))
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("settings.privacyPolicyButton")
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }

            if showToast {
                FloatingToastPill(message: toastMessage)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 12)
                    .zIndex(1)
            }
        }
        .sheet(isPresented: $showEraseStepsSheet) {
            EraseAppStepsSheet(initialPreset: .today) { outcome in
                presentToast(outcome.message)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPrivacyPolicySheet) {
            PrivacyPolicySheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $activeLimitSheet) { kind in
            switch kind {
            case .daily:
                CustomStepCapSheet(
                    navigationTitle: lang.str(.dailyStepLimit),
                    headerLabel: lang.str(.customDailyMaxHeader),
                    currentLimit: dailyStepLimit,
                    allowedRange: AppSettingsBounds.dailyStepLimitRange,
                    saveButtonTitle: lang.str(.saveDailyLimit),
                    identifierPrefix: "settings.dailyLimit"
                ) { updatedLimit in
                    dailyStepLimit = updatedLimit
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            case .single:
                CustomStepCapSheet(
                    navigationTitle: lang.str(.singleInjectionLimit),
                    headerLabel: lang.str(.customSingleCapHeader),
                    currentLimit: maxSingleInjection,
                    allowedRange: AppSettingsBounds.maxSingleInjectionRange,
                    saveButtonTitle: lang.str(.saveInjectionLimit),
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
        let formattedValue = L10n.stepsCount(value.wrappedValue, language: lang)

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
                                Text(lang.str(.custom))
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
                        .accessibilityLabel(L10n.editCustomLabel(title, language: lang))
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
                    .accessibilityLabel(L10n.decreaseLabel(title, language: lang))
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
                    .accessibilityLabel(L10n.increaseLabel(title, language: lang))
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

    private func presentToast(_ message: String) {
        toastMessage = message
        toastDismissTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            showToast = true
        }
        toastDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.0))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                showToast = false
            }
        }
    }
}
