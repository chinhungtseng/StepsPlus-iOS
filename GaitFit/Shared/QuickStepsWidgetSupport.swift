import AppIntents
import Foundation
import HealthKit
import OSLog
import WidgetKit

nonisolated enum QuickStepsWidgetSpec {
    static let kind = "com.chinhungtseng.GaitFit.QuickStepsWidget"
    static let allowedPresetAmounts: [Int] = [100, 1_000, 10_000]
    static let maxSafeDailySteps: Double = 500_000
    static let autoWalkDeepLink = URL(string: "gaitfit://autowalk")

    static func isAllowedPreset(_ amount: Int) -> Bool {
        allowedPresetAmounts.contains(amount)
    }
}

nonisolated struct WidgetFeedbackState: Equatable, Sendable {
    let message: String
    let isError: Bool
    let timestamp: Date

    private static let messageKey = "widget.quickSteps.feedback.message"
    private static let isErrorKey = "widget.quickSteps.feedback.isError"
    private static let timestampKey = "widget.quickSteps.feedback.timestamp"

    static func save(
        message: String,
        isError: Bool,
        now: Date = Date(),
        defaults: UserDefaults = .standard
    ) {
        defaults.set(message, forKey: messageKey)
        defaults.set(isError, forKey: isErrorKey)
        defaults.set(now.timeIntervalSince1970, forKey: timestampKey)
    }

    static func loadRecent(
        now: Date = Date(),
        maxAge: TimeInterval = 12,
        defaults: UserDefaults = .standard
    ) -> WidgetFeedbackState? {
        guard let message = defaults.string(forKey: messageKey), !message.isEmpty else {
            return nil
        }
        let savedTimestamp = defaults.double(forKey: timestampKey)
        guard savedTimestamp > 0 else { return nil }
        let date = Date(timeIntervalSince1970: savedTimestamp)
        guard now.timeIntervalSince(date) <= maxAge else { return nil }
        let isError = defaults.bool(forKey: isErrorKey)
        return WidgetFeedbackState(message: message, isError: isError, timestamp: date)
    }

    static func clear(defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: messageKey)
        defaults.removeObject(forKey: isErrorKey)
        defaults.removeObject(forKey: timestampKey)
    }
}

nonisolated enum WidgetHealthKitHelper {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.chinhungtseng.GaitFit.Widget",
        category: "QuickStepsWidget"
    )

    static func fetchTodayTotalSteps(now: Date = Date()) async -> Double? {
        guard HKHealthStore.isHealthDataAvailable(),
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            return nil
        }

        let healthStore = HKHealthStore()
        let startOfDay = Calendar.current.startOfDay(for: now)
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                if let error {
                    logger.error("Widget step fetch failed: \(error.localizedDescription, privacy: .private)")
                    continuation.resume(returning: nil)
                    return
                }
                let total = result?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                continuation.resume(returning: max(0, total))
            }
            healthStore.execute(query)
        }
    }

    static func injectPresetSteps(amount: Int, now: Date = Date()) async -> (success: Bool, message: String) {
        guard QuickStepsWidgetSpec.isAllowedPreset(amount) else {
            return (false, "Unsupported preset")
        }

        guard HKHealthStore.isHealthDataAvailable(),
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            return (false, "Health unavailable")
        }

        let healthStore = HKHealthStore()
        let authStatus = healthStore.authorizationStatus(for: stepType)
        if authStatus == .sharingDenied {
            return (false, "Enable Health in GaitFit")
        }

        if let todayTotal = await fetchTodayTotalSteps(now: now),
            todayTotal + Double(amount) > QuickStepsWidgetSpec.maxSafeDailySteps
        {
            return (false, "Daily safety cap reached")
        }

        let startDate = now.addingTimeInterval(-10)
        let quantity = HKQuantity(unit: HKUnit.count(), doubleValue: Double(amount))
        let sample = HKQuantitySample(type: stepType, quantity: quantity, start: startDate, end: now)

        let saved: Result<Void, Error> = await withCheckedContinuation { continuation in
            healthStore.save(sample) { success, error in
                if success {
                    continuation.resume(returning: .success(()))
                } else {
                    let fallbackError = NSError(
                        domain: Bundle.main.bundleIdentifier ?? "com.chinhungtseng.GaitFit.Widget",
                        code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "Open GaitFit to allow Health"]
                    )
                    continuation.resume(returning: .failure(error ?? fallbackError))
                }
            }
        }

        switch saved {
        case .success:
            return (true, "+\(amount.formatted(.number))")
        case .failure(let error):
            logger.error("Widget step save failed: \(error.localizedDescription, privacy: .private)")
            return (false, "Open GaitFit to allow Health")
        }
    }
}

/// Executes silently in the background (`openAppWhenRun = false`) when tapped on the Home Screen Widget
/// or invoked via Shortcuts / Control Center.
struct QuickAddPresetStepsIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Preset Steps"
    static let description = IntentDescription(
        "Immediately adds 100, 1,000, or 10,000 steps to Apple Health without opening GaitFit."
    )
    static let openAppWhenRun: Bool = false

    @Parameter(title: "Step Preset")
    var amount: Int

    init() {
        self.amount = 1_000
    }

    init(amount: Int) {
        self.amount = amount
    }

    func perform() async throws -> some IntentResult {
        let outcome = await WidgetHealthKitHelper.injectPresetSteps(amount: amount)
        WidgetFeedbackState.save(message: outcome.message, isError: !outcome.success)
        WidgetCenter.shared.reloadTimelines(ofKind: QuickStepsWidgetSpec.kind)
        return .result()
    }
}
