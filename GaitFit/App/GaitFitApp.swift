import SwiftUI
import UserNotifications

@main
struct GaitFitApp: App {
    @UIApplicationDelegateAdaptor(GaitFitAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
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
                .task {
                    QuickActionRouter.syncShortcutItems(language: activeLanguage)
                }
                .onChange(of: appLanguageCode) { _, _ in
                    QuickActionRouter.syncShortcutItems(language: activeLanguage)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .active:
                        AutoWalkManager.shared.handleSceneDidBecomeActive()
                    case .background:
                        QuickActionRouter.syncShortcutItems(language: activeLanguage)
                    default:
                        break
                    }
                }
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
            defaults.removeObject(forKey: AppSettingsKey.keepScreenAwake)
            defaults.removeObject(forKey: AppSettingsKey.enableLiveActivity)
            defaults.removeObject(forKey: AppSettingsKey.liveActivityInterval)
            defaults.removeObject(forKey: AppSettingsKey.walkPresets)
            defaults.removeObject(forKey: AppSettingsKey.quickPresets)
            AutoWalkManager.clearSavedCheckpoint(in: defaults)
            WalkPresetStore.shared.resetForTesting()
            QuickPresetStore.shared.resetForTesting()
            QuickActionRouter.shared.resetForTesting()

            let quickActionPrefix = "--uitesting-quick-action="
            if let rawArg = arguments.first(where: { $0.hasPrefix(quickActionPrefix) }) {
                let value = String(rawArg.dropFirst(quickActionPrefix.count))
                if let action = HomeQuickAction.from(testingArgument: value) {
                    QuickActionRouter.shared.enqueue(action)
                }
            }

            let initialSteps: [Double] = arguments.contains("--uitesting-seed-steps") ? [1_500] : []
            var historicalAppEntries: [TimestampedStepEntry] = []
            if arguments.contains("--uitesting-seed-yesterday") {
                let calendar = Calendar.current
                let yesterdayNoon =
                    calendar.date(byAdding: .hour, value: -12, to: calendar.startOfDay(for: Date()))
                    ?? Date().addingTimeInterval(-86_400)
                historicalAppEntries.append(
                    TimestampedStepEntry(date: yesterdayNoon, steps: 3_200, sourceName: "GaitFit")
                )
            }
            var externalEntries: [TimestampedStepEntry] = []
            if arguments.contains("--uitesting-seed-multisource") {
                let now = Date()
                externalEntries = [
                    TimestampedStepEntry(date: now, steps: 800, sourceName: "iPhone"),
                    TimestampedStepEntry(date: now, steps: 600, sourceName: "Apple Watch"),
                ]
            }
            StepManager.shared.configureForTesting(
                store: InMemoryHealthStepStore(
                    initialEntries: initialSteps,
                    historicalAppEntries: historicalAppEntries,
                    externalEntries: externalEntries
                )
            )
            AutoWalkManager.shared.configureForUITesting()
        }
    #endif
}
