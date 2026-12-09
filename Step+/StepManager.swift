import Foundation
import HealthKit
import Observation

struct StepSourceStat: Identifiable, Hashable, Sendable {
    var id: String { name }
    let name: String
    let steps: Double
}

struct TodayStepStats: Sendable {
    let totalSteps: Double
    let sources: [StepSourceStat]
}

@Observable
class StepManager {
    static let shared = StepManager()
    nonisolated static let maxSingleInjection: Double = 50_000

    let healthStore = HKHealthStore()

    private(set) var todaySteps: Double = 0
    private(set) var hasLoadedTodaySteps: Bool = false

    @ObservationIgnored private var cachedDayStart: Date?
    @ObservationIgnored private var hasRequestedReadAuth = false
    @ObservationIgnored private var hasRequestedWriteAuth = false

    // --- AUTHORIZATION (Cached in memory to avoid hundreds of redundant calls) ---
    private func ensureAuthorization(
        write: Bool,
        stepType: HKQuantityType,
        completion: @escaping (Bool, String?) -> Void
    ) {
        let alreadyRequested = write ? hasRequestedWriteAuth : (hasRequestedReadAuth || hasRequestedWriteAuth)
        if alreadyRequested {
            if write && healthStore.authorizationStatus(for: stepType) == .sharingDenied {
                DispatchQueue.main.async {
                    completion(false, "HealthKit write permission is denied. Enable it in Settings > Health > Data Access.")
                }
                return
            }
            completion(true, nil)
            return
        }

        let toShare: Set<HKSampleType>? = write ? [stepType] : nil
        healthStore.requestAuthorization(toShare: toShare, read: [stepType]) { success, error in
            guard success else {
                let message = error?.localizedDescription ?? "Permission denied."
                DispatchQueue.main.async { completion(false, message) }
                return
            }

            DispatchQueue.main.async {
                self.hasRequestedReadAuth = true
                if write {
                    self.hasRequestedWriteAuth = true
                }

                if write && self.healthStore.authorizationStatus(for: stepType) == .sharingDenied {
                    completion(false, "HealthKit write permission is denied. Enable it in Settings > Health > Data Access.")
                    return
                }
                completion(true, nil)
            }
        }
    }

    // --- ADD STEPS ---
    func inject(steps: Double, completion: @escaping (Bool, String) -> Void) {
        guard steps > 0 else {
            DispatchQueue.main.async { completion(false, "Steps must be greater than 0.") }
            return
        }

        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            DispatchQueue.main.async { completion(false, "HealthKit is not available.") }
            return
        }

        ensureAuthorization(write: true, stepType: stepType) { authorized, errorMessage in
            guard authorized else {
                DispatchQueue.main.async { completion(false, errorMessage ?? "Permission denied.") }
                return
            }

            let quantity = HKQuantity(unit: HKUnit.count(), doubleValue: steps)
            let now = Date()
            let sample = HKQuantitySample(type: stepType, quantity: quantity, start: now, end: now)

            self.healthStore.save(sample) { success, error in
                DispatchQueue.main.async {
                    if success {
                        self.recordCachedDelta(steps)
                        completion(true, "\(Int(steps.rounded()).formatted(.number)) steps added")
                    } else if let error = error {
                        completion(false, "Error: \(error.localizedDescription)")
                    } else {
                        completion(false, "Failed to save steps to HealthKit.")
                    }
                }
            }
        }
    }

    // --- DEDUCT STEPS (Bounded first query to avoid scanning entire HealthKit history) ---
    func deduct(stepsToRemove: Double, completion: @escaping (Bool, String) -> Void) {
        guard stepsToRemove > 0 else {
            DispatchQueue.main.async { completion(false, "Steps must be greater than 0.") }
            return
        }

        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            DispatchQueue.main.async { completion(false, "HealthKit is not available.") }
            return
        }

        ensureAuthorization(write: true, stepType: stepType) { authorized, errorMessage in
            guard authorized else {
                DispatchQueue.main.async { completion(false, errorMessage ?? "Permission denied.") }
                return
            }

            self.executeDeductQuery(
                stepType: stepType,
                stepsToRemove: stepsToRemove,
                limit: 100,
                allowFallbackExpand: true,
                completion: completion
            )
        }
    }

    private func executeDeductQuery(
        stepType: HKQuantityType,
        stepsToRemove: Double,
        limit: Int,
        allowFallbackExpand: Bool,
        completion: @escaping (Bool, String) -> Void
    ) {
        let sourcePredicate = HKQuery.predicateForObjects(from: HKSource.default())
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        let query = HKSampleQuery(
            sampleType: stepType,
            predicate: sourcePredicate,
            limit: limit,
            sortDescriptors: [sortDescriptor]
        ) { _, results, error in
            guard let samples = results as? [HKQuantitySample], error == nil else {
                let message = error?.localizedDescription ?? "Could not find past steps."
                DispatchQueue.main.async { completion(false, message) }
                return
            }

            var stepsFound: Double = 0
            var samplesToDelete: [HKQuantitySample] = []

            for sample in samples {
                if stepsFound >= stepsToRemove { break }
                samplesToDelete.append(sample)
                stepsFound += sample.quantity.doubleValue(for: HKUnit.count())
            }

            // Expand only if the bounded batch wasn't enough and more history may exist
            if allowFallbackExpand && limit != HKObjectQueryNoLimit && samples.count == limit && stepsFound < stepsToRemove {
                self.executeDeductQuery(
                    stepType: stepType,
                    stepsToRemove: stepsToRemove,
                    limit: HKObjectQueryNoLimit,
                    allowFallbackExpand: false,
                    completion: completion
                )
                return
            }

            guard let lastDeletedSample = samplesToDelete.last else {
                DispatchQueue.main.async {
                    completion(false, "No past \(Bundle.main.appName) entries found to delete.")
                }
                return
            }

            self.healthStore.delete(samplesToDelete) { success, error in
                guard success else {
                    let message = error?.localizedDescription ?? "Failed to deduct steps."
                    DispatchQueue.main.async { completion(false, message) }
                    return
                }

                let excessSteps = stepsFound - stepsToRemove
                if excessSteps > 0.5 {
                    let remainderQuantity = HKQuantity(unit: HKUnit.count(), doubleValue: excessSteps.rounded())
                    let remainderSample = HKQuantitySample(
                        type: stepType,
                        quantity: remainderQuantity,
                        start: lastDeletedSample.startDate,
                        end: lastDeletedSample.endDate
                    )

                    self.healthStore.save(remainderSample) { savedRemainder, _ in
                        DispatchQueue.main.async {
                            if savedRemainder {
                                self.recordCachedDelta(-stepsToRemove)
                                completion(true, "Deducted \(Int(stepsToRemove.rounded()).formatted(.number)) steps")
                            } else {
                                self.recordCachedDelta(-stepsFound)
                                completion(true, "Deducted ~\(Int(stepsFound.rounded()).formatted(.number)) steps")
                            }
                        }
                    }
                } else {
                    DispatchQueue.main.async {
                        self.recordCachedDelta(-stepsFound)
                        completion(true, "Deducted \(Int(stepsFound.rounded()).formatted(.number)) steps")
                    }
                }
            }
        }
        healthStore.execute(query)
    }

    // --- FAST DEDUPLICATED DAILY TOTAL (HKStatisticsQuery, SQLite-aggregated) ---
    func fetchTodayTotalSteps(
        requestWritePermission: Bool = false,
        completion: @escaping (_ total: Double, _ querySucceeded: Bool) -> Void
    ) {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            DispatchQueue.main.async { completion(0, false) }
            return
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            DispatchQueue.main.async { completion(0, false) }
            return
        }
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: endOfDay, options: .strictStartDate)

        ensureAuthorization(write: requestWritePermission, stepType: stepType) { authorized, _ in
            guard authorized else {
                DispatchQueue.main.async { completion(0, false) }
                return
            }

            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, error in
                guard let statistics, error == nil else {
                    DispatchQueue.main.async { completion(0, false) }
                    return
                }

                let total = statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0
                DispatchQueue.main.async {
                    self.updateCachedTodaySteps(total, dayStart: startOfDay)
                    completion(total, true)
                }
            }
            self.healthStore.execute(query)
        }
    }

    // --- FETCH STATISTICS (Deduplicated Apple Health Total + Pre-Sorted Sources) ---
    func fetchTodayStepStats(completion: @escaping (TodayStepStats) -> Void) {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            DispatchQueue.main.async { completion(TodayStepStats(totalSteps: 0, sources: [])) }
            return
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            DispatchQueue.main.async { completion(TodayStepStats(totalSteps: 0, sources: [])) }
            return
        }
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: endOfDay, options: .strictStartDate)

        ensureAuthorization(write: false, stepType: stepType) { authorized, _ in
            guard authorized else {
                DispatchQueue.main.async { completion(TodayStepStats(totalSteps: 0, sources: [])) }
                return
            }

            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: [.cumulativeSum, .separateBySource]
            ) { _, statistics, error in
                guard let statistics, error == nil else {
                    DispatchQueue.main.async { completion(TodayStepStats(totalSteps: 0, sources: [])) }
                    return
                }

                let deduplicatedTotal = statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0
                var byName: [String: Double] = [:]
                if let sources = statistics.sources {
                    for source in sources {
                        if let qty = statistics.sumQuantity(for: source) {
                            let val = qty.doubleValue(for: .count())
                            if val > 0 {
                                byName[source.name, default: 0] += val
                            }
                        }
                    }
                }

                let sortedSources = byName
                    .map { StepSourceStat(name: $0.key, steps: $0.value) }
                    .sorted { $0.steps > $1.steps }

                DispatchQueue.main.async {
                    self.updateCachedTodaySteps(deduplicatedTotal, dayStart: startOfDay)
                    completion(TodayStepStats(totalSteps: deduplicatedTotal, sources: sortedSources))
                }
            }
            self.healthStore.execute(query)
        }
    }

    func fetchTodayStepStats() async -> TodayStepStats {
        await withCheckedContinuation { continuation in
            fetchTodayStepStats { stats in
                continuation.resume(returning: stats)
            }
        }
    }

    func refreshTodayTotalAsync() async {
        await withCheckedContinuation { continuation in
            fetchTodayTotalSteps { _, _ in
                continuation.resume()
            }
        }
    }

    // --- SAFE INJECTION WITH USER LIMITS ---
    func injectSafely(
        steps: Double,
        completion: @escaping (_ success: Bool, _ errorMessage: String?, _ warningMessage: String?) -> Void
    ) {
        guard steps > 0 else {
            DispatchQueue.main.async { completion(false, "Steps must be greater than 0.", nil) }
            return
        }

        let defaults = UserDefaults.standard
        let enableDailyLimit = (defaults.object(forKey: "enableDailyLimit") as? Bool) ?? true
        let dailyLimit = defaults.object(forKey: "dailyStepLimit") as? Int ?? 25000
        let enableThresholdAlert = (defaults.object(forKey: "enableThresholdAlert") as? Bool) ?? false
        let thresholdPct = defaults.object(forKey: "thresholdPercentage") as? Int ?? 80

        if !enableDailyLimit {
            self.inject(steps: steps) { success, message in
                completion(success, message, nil)
            }
            return
        }

        // Fast SQLite-aggregated cumulativeSum check with cached authorization
        self.fetchTodayTotalSteps(requestWritePermission: true) { fetchedTotal, querySucceeded in
            let currentTotal = querySucceeded ? fetchedTotal : self.currentCachedTodaySteps()
            let newTotal = currentTotal + steps

            if newTotal > Double(dailyLimit) {
                let overage = Int((newTotal - Double(dailyLimit)).rounded(.up))
                DispatchQueue.main.async {
                    completion(false, "Daily Limit Reached!\nThis injection exceeds your maximum by \(overage.formatted(.number)) steps.", nil)
                }
            } else {
                var warning: String? = nil
                if enableThresholdAlert {
                    let thresholdSteps = Double(dailyLimit) * (Double(thresholdPct) / 100.0)
                    if newTotal >= thresholdSteps && currentTotal < thresholdSteps {
                        warning = "You have reached \(thresholdPct)% of your daily limit (\(Int(newTotal.rounded()).formatted(.number)) / \(dailyLimit.formatted(.number)) steps)."
                    }
                }

                self.inject(steps: steps) { success, message in
                    DispatchQueue.main.async {
                        completion(success, message, warning)
                    }
                }
            }
        }
    }

    func injectSafely(steps: Double) async -> (success: Bool, message: String?, warning: String?) {
        await withCheckedContinuation { continuation in
            injectSafely(steps: steps) { success, message, warning in
                continuation.resume(returning: (success, message, warning))
            }
        }
    }

    private func updateCachedTodaySteps(_ total: Double, dayStart: Date) {
        cachedDayStart = dayStart
        todaySteps = total
        hasLoadedTodaySteps = true
    }

    private func currentCachedTodaySteps() -> Double {
        let todayStart = Calendar.current.startOfDay(for: Date())
        if cachedDayStart == todayStart {
            return todaySteps
        }
        cachedDayStart = todayStart
        todaySteps = 0
        return 0
    }

    private func recordCachedDelta(_ delta: Double) {
        let todayStart = Calendar.current.startOfDay(for: Date())
        if cachedDayStart == todayStart {
            todaySteps = max(0, todaySteps + delta)
        } else {
            cachedDayStart = todayStart
            todaySteps = max(0, delta)
        }
        hasLoadedTodaySteps = true
    }
}
