import Foundation

@testable import GaitFit

@MainActor
final class MockHealthStepStore: HealthStepStore {
    var isAvailable: Bool = true
    var shouldFailSave: Bool = false
    var saveFailureMessage: String = "Simulated HealthKit write failure."
    var shouldFailRead: Bool = false
    var entries: [Double] = []
    var externalSourceSteps: [String: Double] = [:]

    private(set) var savedBatches: [Double] = []

    init(initialEntries: [Double] = []) {
        self.entries = initialEntries
    }

    nonisolated deinit {}

    func saveSteps(
        _ steps: Double,
        completion: @escaping @MainActor (Bool, String) -> Void
    ) {
        guard isAvailable else {
            completion(false, "HealthKit is not available.")
            return
        }
        guard !shouldFailSave else {
            completion(false, saveFailureMessage)
            return
        }
        entries.append(steps)
        savedBatches.append(steps)
        completion(true, "\(Int(steps.rounded()).formatted(.number)) steps added")
    }

    func deductAppSteps(
        _ stepsToRemove: Double,
        completion: @escaping @MainActor (DeductOutcome) -> Void
    ) {
        guard isAvailable else {
            completion(DeductOutcome(success: false, actualDeducted: 0, message: "HealthKit is not available."))
            return
        }
        guard !entries.isEmpty else {
            completion(
                DeductOutcome(
                    success: false,
                    actualDeducted: 0,
                    message: "No past GaitFit entries found to delete."
                )
            )
            return
        }

        var removed: Double = 0
        while !entries.isEmpty && removed < stepsToRemove {
            removed += entries.removeLast()
        }

        let excess = removed - stepsToRemove
        if excess > 0.5 {
            entries.append(excess.rounded())
            completion(
                DeductOutcome(
                    success: true,
                    actualDeducted: stepsToRemove,
                    message: "Deducted \(Int(stepsToRemove.rounded()).formatted(.number)) steps"
                )
            )
        } else {
            completion(
                DeductOutcome(
                    success: true,
                    actualDeducted: removed,
                    message: "Deducted \(Int(removed.rounded()).formatted(.number)) steps"
                )
            )
        }
    }

    func fetchTodayTotalSteps(
        requestWritePermission: Bool,
        completion: @escaping @MainActor (_ total: Double, _ succeeded: Bool) -> Void
    ) {
        guard isAvailable, !shouldFailRead else {
            completion(0, false)
            return
        }
        let appTotal = entries.reduce(0, +)
        let externalTotal = externalSourceSteps.values.reduce(0, +)
        completion(appTotal + externalTotal, true)
    }

    func fetchTodayStepStats(
        completion: @escaping @MainActor (TodayStepStats) -> Void
    ) {
        guard isAvailable, !shouldFailRead else {
            completion(TodayStepStats(totalSteps: 0, sources: []))
            return
        }
        let appTotal = entries.reduce(0, +)
        var allSources = externalSourceSteps
        if appTotal > 0 {
            allSources["GaitFit"] = appTotal
        }
        let sorted =
            allSources
            .map { StepSourceStat(name: $0.key, steps: $0.value) }
            .sorted { $0.steps > $1.steps }
        let total = allSources.values.reduce(0, +)
        completion(TodayStepStats(totalSteps: total, sources: sorted))
    }

    func fetchStepAnalytics(
        completion: @escaping @MainActor (StepAnalyticsSnapshot) -> Void
    ) {
        guard isAvailable, !shouldFailRead else {
            completion(.empty)
            return
        }
        let now = Date()
        var timestamped = entries.map { TimestampedStepEntry(date: now, steps: $0, sourceName: "GaitFit") }
        for (sourceName, steps) in externalSourceSteps where steps > 0 {
            timestamped.append(TimestampedStepEntry(date: now, steps: steps, sourceName: sourceName))
        }
        let buckets = StepAnalyticsBuilder.buildBuckets(from: timestamped, now: now)
        fetchTodayStepStats { stats in
            completion(
                StepAnalyticsSnapshot(
                    todayStats: stats,
                    hourlyBuckets: buckets.hourly,
                    recentMinuteBuckets: buckets.recentMinutes,
                    weeklyBuckets: buckets.weekly
                )
            )
        }
    }
}
