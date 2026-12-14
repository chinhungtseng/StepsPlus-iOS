import Foundation

nonisolated enum AppSettingsKey {
    static let isDarkMode = "isDarkMode"
    static let appLanguage = "appLanguage"
    static let enableDailyLimit = "enableDailyLimit"
    static let dailyStepLimit = "dailyStepLimit"
    static let maxSingleInjection = "maxSingleInjection"
    static let enableThresholdAlert = "enableThresholdAlert"
    static let thresholdPercentage = "thresholdPercentage"
    static let humanizeData = "humanizeData"
    static let keepScreenAwake = "keepScreenAwake"
    static let enableLiveActivity = "enableLiveActivity"
    static let liveActivityInterval = "liveActivityInterval"
    static let walkPresets = "walkPresets"
    static let quickPresets = "quickPresets"
}

nonisolated enum AppSettingsBounds {
    static let dailyStepLimitRange = 1_000...500_000
    static let dailyStepLimitSliderRange = 5_000...100_000
    static let defaultDailyStepLimit = 25_000

    static let maxSingleInjectionRange = 1_000...500_000
    static let maxSingleInjectionSliderRange = 5_000...100_000
    static let defaultMaxSingleInjection = 50_000

    static let thresholdPercentageRange = 50...95
    static let defaultThresholdPercentage = 80

    static let liveActivityIntervalRange = 1...60
    static let defaultLiveActivityInterval = 15

    static func clampDailyStepLimit(_ raw: Int) -> Int {
        clamp(raw, to: dailyStepLimitRange)
    }

    static func clampMaxSingleInjection(_ raw: Int) -> Int {
        clamp(raw, to: maxSingleInjectionRange)
    }

    /// Parses a user-entered custom daily maximum (accepting grouping separators) and clamps to safe bounds.
    static func parseCustomDailyStepLimit(_ rawText: String) -> Int? {
        parseCustomLimit(rawText, range: dailyStepLimitRange)
    }

    /// Parses a user-entered custom single-injection cap and clamps to safe bounds.
    static func parseCustomMaxSingleInjection(_ rawText: String) -> Int? {
        parseCustomLimit(rawText, range: maxSingleInjectionRange)
    }

    static func parseCustomLimit(_ rawText: String, range: ClosedRange<Int>) -> Int? {
        let cleaned =
            rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard !cleaned.isEmpty, cleaned.allSatisfy(\.isNumber), let parsed = Int(cleaned), parsed > 0 else {
            return nil
        }
        return clamp(parsed, to: range)
    }

    private static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(range.upperBound, max(range.lowerBound, value))
    }
}

nonisolated struct AppSettingsReader: Sendable {
    let isDarkMode: Bool
    let appLanguage: AppLanguage
    let enableDailyLimit: Bool
    let dailyStepLimit: Int
    let maxSingleInjection: Int
    let enableThresholdAlert: Bool
    let thresholdPercentage: Int
    let humanizeData: Bool
    let keepScreenAwake: Bool
    let enableLiveActivity: Bool
    let liveActivityInterval: Int

    static func load(from defaults: UserDefaults = .standard) -> AppSettingsReader {
        let isDarkMode = (defaults.object(forKey: AppSettingsKey.isDarkMode) as? Bool) ?? false
        let appLanguage = AppLanguage.current(from: defaults)
        let enableDailyLimit = (defaults.object(forKey: AppSettingsKey.enableDailyLimit) as? Bool) ?? true
        let rawDailyLimit =
            (defaults.object(forKey: AppSettingsKey.dailyStepLimit) as? Int)
            ?? AppSettingsBounds.defaultDailyStepLimit
        let rawMaxSingle =
            (defaults.object(forKey: AppSettingsKey.maxSingleInjection) as? Int)
            ?? AppSettingsBounds.defaultMaxSingleInjection
        let enableThresholdAlert =
            (defaults.object(forKey: AppSettingsKey.enableThresholdAlert) as? Bool) ?? false
        let rawThreshold =
            (defaults.object(forKey: AppSettingsKey.thresholdPercentage) as? Int)
            ?? AppSettingsBounds.defaultThresholdPercentage
        let humanizeData = (defaults.object(forKey: AppSettingsKey.humanizeData) as? Bool) ?? true
        let keepScreenAwake = (defaults.object(forKey: AppSettingsKey.keepScreenAwake) as? Bool) ?? true
        let enableLiveActivity =
            (defaults.object(forKey: AppSettingsKey.enableLiveActivity) as? Bool) ?? true
        let rawInterval =
            (defaults.object(forKey: AppSettingsKey.liveActivityInterval) as? Int)
            ?? AppSettingsBounds.defaultLiveActivityInterval

        return AppSettingsReader(
            isDarkMode: isDarkMode,
            appLanguage: appLanguage,
            enableDailyLimit: enableDailyLimit,
            dailyStepLimit: AppSettingsBounds.clampDailyStepLimit(rawDailyLimit),
            maxSingleInjection: AppSettingsBounds.clampMaxSingleInjection(rawMaxSingle),
            enableThresholdAlert: enableThresholdAlert,
            thresholdPercentage: min(
                AppSettingsBounds.thresholdPercentageRange.upperBound,
                max(AppSettingsBounds.thresholdPercentageRange.lowerBound, rawThreshold)
            ),
            humanizeData: humanizeData,
            keepScreenAwake: keepScreenAwake,
            enableLiveActivity: enableLiveActivity,
            liveActivityInterval: min(
                AppSettingsBounds.liveActivityIntervalRange.upperBound,
                max(AppSettingsBounds.liveActivityIntervalRange.lowerBound, rawInterval)
            )
        )
    }
}
