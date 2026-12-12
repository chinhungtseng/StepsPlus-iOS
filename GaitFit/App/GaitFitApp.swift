import SwiftUI
import UserNotifications

@main
struct GaitFitApp: App {
    @AppStorage(AppSettingsKey.isDarkMode) private var isDarkMode = false
    @AppStorage(AppSettingsKey.appLanguage) private var appLanguageCode = AppLanguage.defaultLanguage.rawValue

    private var activeLanguage: AppLanguage {
        AppLanguage.resolved(from: appLanguageCode)
    }

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared

        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("--uitesting") {
                Self.configureUITestingEnvironment(arguments: arguments)
            }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(isDarkMode ? .dark : .light)
                .environment(\.appLanguage, activeLanguage)
                .environment(\.locale, activeLanguage.locale)
        }
    }

    #if DEBUG
        private static func configureUITestingEnvironment(arguments: [String]) {
            let defaults = UserDefaults.standard
            defaults.removeObject(forKey: AppSettingsKey.isDarkMode)
            defaults.removeObject(forKey: AppSettingsKey.appLanguage)
            defaults.removeObject(forKey: AppSettingsKey.enableDailyLimit)
            defaults.removeObject(forKey: AppSettingsKey.dailyStepLimit)
            defaults.removeObject(forKey: AppSettingsKey.maxSingleInjection)
            defaults.removeObject(forKey: AppSettingsKey.enableThresholdAlert)
            defaults.removeObject(forKey: AppSettingsKey.thresholdPercentage)
            defaults.removeObject(forKey: AppSettingsKey.humanizeData)
            defaults.removeObject(forKey: AppSettingsKey.enableLiveActivity)
            defaults.removeObject(forKey: AppSettingsKey.liveActivityInterval)
            defaults.removeObject(forKey: AppSettingsKey.walkPresets)
            defaults.removeObject(forKey: AppSettingsKey.quickPresets)
            AutoWalkManager.clearSavedCheckpoint(in: defaults)
            WalkPresetStore.shared.resetForTesting()
            QuickPresetStore.shared.resetForTesting()

            let initialSteps: [Double] = arguments.contains("--uitesting-seed-steps") ? [1_500] : []
            StepManager.shared.configureForTesting(
                store: InMemoryHealthStepStore(initialEntries: initialSteps)
            )
            AutoWalkManager.shared.configureForUITesting()
        }
    #endif
}
