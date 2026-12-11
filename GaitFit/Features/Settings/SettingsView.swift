import SwiftUI

struct SettingsView: View {
    @AppStorage(AppSettingsKey.isDarkMode) private var isDarkMode = false
    @AppStorage(AppSettingsKey.enableDailyLimit) private var enableDailyLimit = true
    @AppStorage(AppSettingsKey.dailyStepLimit) private var dailyStepLimit = AppSettingsBounds.defaultDailyStepLimit
    @AppStorage(AppSettingsKey.enableThresholdAlert) private var enableThresholdAlert = false
    @AppStorage(AppSettingsKey.thresholdPercentage)
    private var thresholdPercentage = AppSettingsBounds.defaultThresholdPercentage
    @AppStorage(AppSettingsKey.enableLiveActivity) private var enableLiveActivity = true
    @AppStorage(AppSettingsKey.liveActivityInterval)
    private var liveActivityInterval = AppSettingsBounds.defaultLiveActivityInterval

    @State private var showCustomLimitSheet = false

    private var dailyLimitSliderBinding: Binding<Double> {
        Binding(
            get: {
                let sliderRange = AppSettingsBounds.dailyStepLimitSliderRange
                return Double(min(sliderRange.upperBound, max(sliderRange.lowerBound, dailyStepLimit)))
            },
            set: { newValue in
                let snapped = Int((newValue / 1_000.0).rounded()) * 1_000
                dailyStepLimit = AppSettingsBounds.clampDailyStepLimit(snapped)
            }
        )
    }

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: isDarkMode ? AppTheme.accentSecondary : AppTheme.accent)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Settings")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                            .accessibilityIdentifier("settings.title")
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
                            .accessibilityIdentifier("settings.darkThemeToggle")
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
                            .accessibilityIdentifier("settings.dailyLimitToggle")

                            if enableDailyLimit {
                                Divider().overlay(AppTheme.hairline)

                                dailyStepLimitSection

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
                                .accessibilityIdentifier("settings.thresholdToggle")

                                if enableThresholdAlert {
                                    Divider().overlay(AppTheme.hairline)

                                    CleanStepperRow(
                                        title: "Warning Threshold",
                                        valueText: "\(thresholdPercentage)% of limit",
                                        accentColor: AppTheme.warning,
                                        value: $thresholdPercentage,
                                        range: AppSettingsBounds.thresholdPercentageRange,
                                        step: 5,
                                        identifierPrefix: "settings.threshold"
                                    )
                                }
                            }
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
                            .accessibilityIdentifier("settings.liveActivityToggle")

                            if enableLiveActivity {
                                Divider().overlay(AppTheme.hairline)

                                CleanStepperRow(
                                    title: "Refresh Interval",
                                    valueText: "Every \(liveActivityInterval)s",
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
        .sheet(isPresented: $showCustomLimitSheet) {
            CustomDailyLimitSheet(currentLimit: dailyStepLimit) { updatedLimit in
                dailyStepLimit = updatedLimit
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sensoryFeedback(.selection, trigger: dailyStepLimit)
        .sensoryFeedback(.selection, trigger: thresholdPercentage)
        .sensoryFeedback(.selection, trigger: liveActivityInterval)
    }

    private var dailyStepLimitSection: some View {
        let fullRange = AppSettingsBounds.dailyStepLimitRange
        let sliderRange = AppSettingsBounds.dailyStepLimitSliderRange

        return VStack(spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily Step Limit")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.ink)

                    HStack(spacing: 8) {
                        Text("\(dailyStepLimit.formatted(.number)) steps")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(AppTheme.accent)
                            .accessibilityIdentifier("settings.dailyLimit.value")

                        Button {
                            showCustomLimitSheet = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "pencil")
                                    .font(.system(size: 10, weight: .bold))
                                Text("Custom")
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
                        .accessibilityLabel("Edit custom daily step limit")
                        .accessibilityIdentifier("settings.dailyLimit.editButton")
                    }
                }

                Spacer()

                HStack(spacing: 0) {
                    Button {
                        dailyStepLimit = max(fullRange.lowerBound, dailyStepLimit - 1_000)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 44, height: 40)
                            .contentShape(Rectangle())
                            .foregroundStyle(
                                dailyStepLimit > fullRange.lowerBound
                                    ? AppTheme.ink
                                    : AppTheme.mutedInk.opacity(0.35)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(dailyStepLimit <= fullRange.lowerBound)
                    .accessibilityLabel("Decrease Daily Step Limit")
                    .accessibilityIdentifier("settings.dailyLimit.decrement")

                    Rectangle()
                        .fill(AppTheme.hairline)
                        .frame(width: 1, height: 20)

                    Button {
                        dailyStepLimit = min(fullRange.upperBound, dailyStepLimit + 1_000)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 44, height: 40)
                            .contentShape(Rectangle())
                            .foregroundStyle(
                                dailyStepLimit < fullRange.upperBound
                                    ? AppTheme.ink
                                    : AppTheme.mutedInk.opacity(0.35)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(dailyStepLimit >= fullRange.upperBound)
                    .accessibilityLabel("Increase Daily Step Limit")
                    .accessibilityIdentifier("settings.dailyLimit.increment")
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
                value: dailyLimitSliderBinding,
                in: Double(sliderRange.lowerBound)...Double(sliderRange.upperBound),
                step: 1_000
            )
            .tint(AppTheme.accent)
            .accessibilityLabel("Daily Step Limit")
            .accessibilityValue("\(dailyStepLimit.formatted(.number)) steps")

            HStack {
                Text("Tap the value to enter any custom cap (1,000–500,000)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(AppTheme.mutedInk)
                Spacer()
            }
        }
    }
}

private struct CustomDailyLimitSheet: View {
    @Environment(\.dismiss) private var dismiss

    let currentLimit: Int
    let onSave: (Int) -> Void

    @State private var inputText: String
    @FocusState private var isFieldFocused: Bool

    private let quickOptions = [10_000, 25_000, 50_000, 100_000, 250_000]

    init(currentLimit: Int, onSave: @escaping (Int) -> Void) {
        self.currentLimit = currentLimit
        self.onSave = onSave
        _inputText = State(initialValue: String(currentLimit))
    }

    private var parsedLimit: Int? {
        AppSettingsBounds.parseCustomDailyStepLimit(inputText)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.canvas.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("CUSTOM DAILY MAXIMUM")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(AppTheme.mutedInk)

                            HStack(spacing: 8) {
                                TextField("25000", text: $inputText)
                                    .keyboardType(.numberPad)
                                    .focused($isFieldFocused)
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.ink)
                                    .accessibilityIdentifier("settings.dailyLimit.customField")

                                Text("steps")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(AppTheme.mutedInk)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(AppTheme.surface)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(AppTheme.border, lineWidth: 1)
                            )

                            Text("Valid range: 1,000 – 500,000 steps (values outside are clamped).")
                                .font(.system(size: 12))
                                .foregroundStyle(AppTheme.mutedInk)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickOptions, id: \.self) { option in
                                    let isSelected = parsedLimit == option
                                    Button {
                                        inputText = String(option)
                                    } label: {
                                        Text("\(option / 1_000)k")
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(isSelected ? AppTheme.ctaForeground : AppTheme.ink)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 7)
                                            .background(
                                                Capsule()
                                                    .fill(isSelected ? AppTheme.ctaBackground : AppTheme.surface)
                                            )
                                            .overlay(
                                                Capsule()
                                                    .strokeBorder(
                                                        isSelected ? Color.clear : AppTheme.border,
                                                        lineWidth: 1
                                                    )
                                            )
                                    }
                                    .buttonStyle(ScalePressButtonStyle())
                                }
                            }
                        }
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    guard let value = parsedLimit else { return }
                    onSave(value)
                    dismiss()
                } label: {
                    Text("Save Daily Limit")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(parsedLimit != nil ? Color.white : AppTheme.mutedInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(
                                    parsedLimit != nil
                                        ? AnyShapeStyle(AppTheme.accentGradient)
                                        : AnyShapeStyle(AppTheme.subtleFill)
                                )
                        )
                }
                .buttonStyle(ScalePressButtonStyle())
                .disabled(parsedLimit == nil)
                .accessibilityIdentifier("settings.dailyLimit.saveButton")
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 14)
                .background(AppTheme.canvas.opacity(0.95))
            }
            .navigationTitle("Daily Step Limit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                isFieldFocused = true
            }
        }
    }
}
