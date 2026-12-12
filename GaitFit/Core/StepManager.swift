import Foundation
import Observation
import WidgetKit

struct StepInjectionResult: Equatable, Sendable {
    let success: Bool
    let message: String?
    let warning: String?
}

@MainActor
@Observable
final class StepManager {
    static let shared = StepManager()
    nonisolated static let defaultMaxSingleInjection: Double = StepInputValidator.defaultMaxSingleInjection

    var currentMaxSingleInjection: Double {
        Double(AppSettingsReader.load(from: defaults).maxSingleInjection)
    }

    private(set) var todaySteps: Double = 0
    private(set) var hasLoadedTodaySteps: Bool = false

    @ObservationIgnored private var store: any HealthStepStore
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let nowProvider: () -> Date
    @ObservationIgnored private var cachedDayStart: Date?

    init(
        store: any HealthStepStore = LiveHealthStepStore(),
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current,
        nowProvider: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.defaults = defaults
        self.calendar = calendar
        self.nowProvider = nowProvider
    }

    nonisolated deinit {}

    #if DEBUG
        func configureForTesting(store: any HealthStepStore) {
            self.store = store
            self.cachedDayStart = nil
            self.todaySteps = 0
            self.hasLoadedTodaySteps = false
        }
    #endif

    // --- ADD STEPS ---
    func inject(
        steps: Double,
        at date: Date? = nil,
        spreadMode: StepSpreadMode = .instant,
        completion: @escaping @MainActor (Bool, String) -> Void
    ) {
        guard steps.isFinite, steps > 0 else {
            completion(false, StepValidationError.nonPositive.localizedDescription)
            return
        }

        let now = nowProvider()
        let targetDate = date ?? now
        guard targetDate <= now.addingTimeInterval(60) else {
            completion(false, L10n.string(.errorFutureDate, defaults: defaults))
            return
        }

        let cap = currentMaxSingleInjection
        guard steps <= cap else {
            completion(
                false,
                StepValidationError.exceedsSingleInjectionCap(max: Int(cap))
                    .localizedDescription
            )
            return
        }

        let isSameDayAsToday = calendar.isDate(targetDate, inSameDayAs: now)
        let customDateForMessage = date
        let language = AppSettingsReader.load(from: defaults).appLanguage

        store.saveSteps(steps, at: targetDate, spreadMode: spreadMode) { [weak self] success, message in
            if success {
                if isSameDayAsToday {
                    self?.recordCachedDelta(steps)
                }
                if let customDateForMessage {
                    completion(
                        true,
                        L10n.stepsAddedAtDate(
                            Int(steps.rounded()),
                            date: customDateForMessage,
                            language: language
                        )
                    )
                    return
                }
            }
            completion(success, message)
        }
    }

    // --- DEDUCT STEPS ---
    func deduct(
        stepsToRemove: Double,
        completion: @escaping @MainActor (Bool, String) -> Void
    ) {
        guard stepsToRemove.isFinite, stepsToRemove > 0 else {
            completion(false, StepValidationError.nonPositive.localizedDescription)
            return
        }

        store.deductAppSteps(stepsToRemove) { [weak self] outcome in
            if outcome.success {
                self?.recordCachedDelta(-outcome.actualDeducted)
            }
            completion(outcome.success, outcome.message)
        }
    }

    // --- FETCH STATISTICS ---
    func fetchTodayStepStats(
        completion: @escaping @MainActor (TodayStepStats) -> Void
    ) {
        store.fetchTodayStepStats { [weak self] stats in
            if let self {
                let dayStart = self.calendar.startOfDay(for: self.nowProvider())
                self.updateCachedTodaySteps(stats.totalSteps, dayStart: dayStart)
            }
            completion(stats)
        }
    }

    func fetchTodayStepStats() async -> TodayStepStats {
        await withCheckedContinuation { continuation in
            fetchTodayStepStats { stats in
                continuation.resume(returning: stats)
            }
        }
    }

    func fetchStepAnalytics() async -> StepAnalyticsSnapshot {
        await withCheckedContinuation { continuation in
            store.fetchStepAnalytics { [weak self] snapshot in
                if let self {
                    let dayStart = self.calendar.startOfDay(for: self.nowProvider())
                    self.updateCachedTodaySteps(snapshot.todayStats.totalSteps, dayStart: dayStart)
                }
                continuation.resume(returning: snapshot)
            }
        }
    }

    func refreshTodayTotalAsync() async {
        await withCheckedContinuation { continuation in
            store.fetchTodayTotalSteps(requestWritePermission: false) { [weak self] total, succeeded in
                if succeeded, let self {
                    let dayStart = self.calendar.startOfDay(for: self.nowProvider())
                    self.updateCachedTodaySteps(total, dayStart: dayStart)
                }
                continuation.resume()
            }
        }
    }

    // --- SAFE INJECTION WITH USER LIMITS ---
    func injectSafely(
        steps: Double,
        at date: Date? = nil,
        spreadMode: StepSpreadMode = .instant,
        completion: @escaping @MainActor (StepInjectionResult) -> Void
    ) {
        guard steps.isFinite, steps > 0 else {
            completion(
                StepInjectionResult(
                    success: false,
                    message: StepValidationError.nonPositive.localizedDescription,
                    warning: nil
                )
            )
            return
        }

        let now = nowProvider()
        let targetDate = date ?? now
        guard targetDate <= now.addingTimeInterval(60) else {
            completion(
                StepInjectionResult(
                    success: false,
                    message: L10n.string(.errorFutureDate, defaults: defaults),
                    warning: nil
                )
            )
            return
        }

        let settings = AppSettingsReader.load(from: defaults)
        let cap = Double(settings.maxSingleInjection)

        guard steps <= cap else {
            completion(
                StepInjectionResult(
                    success: false,
                    message: StepValidationError.exceedsSingleInjectionCap(
                        max: settings.maxSingleInjection
                    ).localizedDescription,
                    warning: nil
                )
            )
            return
        }

        if !settings.enableDailyLimit {
            inject(steps: steps, at: date, spreadMode: spreadMode) { success, message in
                completion(StepInjectionResult(success: success, message: message, warning: nil))
            }
            return
        }

        let isSameDayAsToday = calendar.isDate(targetDate, inSameDayAs: now)
        let handleFetchedTotal: @MainActor (Double, Bool) -> Void = { [weak self] fetchedTotal, succeeded in
            guard let self else { return }

            let currentTotal: Double
            if succeeded {
                if isSameDayAsToday {
                    let dayStart = self.calendar.startOfDay(for: self.nowProvider())
                    self.updateCachedTodaySteps(fetchedTotal, dayStart: dayStart)
                }
                currentTotal = fetchedTotal
            } else {
                // Device may be locked (HealthKit reads inaccessible); fall back to today's cached total if targeting today
                currentTotal = isSameDayAsToday ? self.currentCachedTodaySteps() : 0
            }

            let newTotal = currentTotal + steps

            if newTotal > Double(settings.dailyStepLimit) {
                let overage = Int((newTotal - Double(settings.dailyStepLimit)).rounded(.up))
                completion(
                    StepInjectionResult(
                        success: false,
                        message: L10n.dailyLimitExceeded(overage: overage, language: settings.appLanguage),
                        warning: nil
                    )
                )
                return
            }

            var warning: String?
            if settings.enableThresholdAlert {
                let thresholdSteps =
                    Double(settings.dailyStepLimit)
                    * (Double(settings.thresholdPercentage) / 100.0)
                if newTotal >= thresholdSteps && currentTotal < thresholdSteps {
                    warning = L10n.thresholdWarning(
                        percent: settings.thresholdPercentage,
                        current: Int(newTotal.rounded()),
                        limit: settings.dailyStepLimit,
                        language: settings.appLanguage
                    )
                }
            }

            self.inject(steps: steps, at: date, spreadMode: spreadMode) { success, message in
                completion(StepInjectionResult(success: success, message: message, warning: warning))
            }
        }

        if date == nil {
            store.fetchTodayTotalSteps(requestWritePermission: true, completion: handleFetchedTotal)
        } else {
            store.fetchTotalSteps(forDay: targetDate, requestWritePermission: true, completion: handleFetchedTotal)
        }
    }

    func injectSafely(
        steps: Double,
        at date: Date? = nil,
        spreadMode: StepSpreadMode = .instant
    ) async -> StepInjectionResult {
        await withCheckedContinuation { continuation in
            injectSafely(steps: steps, at: date, spreadMode: spreadMode) { result in
                continuation.resume(returning: result)
            }
        }
    }

    func previewAppSteps(in range: StepEraseRange) async -> AppStepsRangePreview {
        await withCheckedContinuation { continuation in
            store.previewAppSteps(in: range) { preview in
                continuation.resume(returning: preview)
            }
        }
    }

    func eraseAppSteps(in range: StepEraseRange) async -> EraseAppStepsOutcome {
        let outcome: EraseAppStepsOutcome = await withCheckedContinuation { continuation in
            store.eraseAppSteps(in: range) { result in
                continuation.resume(returning: result)
            }
        }
        if outcome.success {
            await refreshTodayTotalAsync()
        }
        return outcome
    }

    private func updateCachedTodaySteps(_ total: Double, dayStart: Date) {
        cachedDayStart = dayStart
        todaySteps = max(0, total)
        hasLoadedTodaySteps = true
        WidgetCenter.shared.reloadTimelines(ofKind: QuickStepsWidgetSpec.kind)
    }

    private func currentCachedTodaySteps() -> Double {
        let todayStart = calendar.startOfDay(for: nowProvider())
        if cachedDayStart == todayStart {
            return todaySteps
        }
        cachedDayStart = todayStart
        todaySteps = 0
        return 0
    }

    private func recordCachedDelta(_ delta: Double) {
        let todayStart = calendar.startOfDay(for: nowProvider())
        if cachedDayStart == todayStart {
            todaySteps = max(0, todaySteps + delta)
        } else {
            cachedDayStart = todayStart
            todaySteps = max(0, delta)
        }
        hasLoadedTodaySteps = true
        WidgetCenter.shared.reloadTimelines(ofKind: QuickStepsWidgetSpec.kind)
    }
}
