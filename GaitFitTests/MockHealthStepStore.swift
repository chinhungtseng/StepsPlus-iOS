import Foundation

@testable import GaitFit

@MainActor
final class MockHealthStepStore: HealthStepStore {
    var isAvailable: Bool = true
    var shouldFailSave: Bool = false
    var saveFailureMessage: String = "Simulated HealthKit write failure."
    var shouldFailRead: Bool = false
    var entries: [Double] = []
    var timestampedAppEntries: [TimestampedStepEntry] = []
    var externalSourceSteps: [String: Double] = [:]
    var externalTimestampedEntries: [TimestampedStepEntry] = []

    private(set) var savedBatches: [Double] = []
    private(set) var savedChunks: [StepSampleChunk] = []

    init(
        initialEntries: [Double] = [],
        timestampedAppEntries: [TimestampedStepEntry] = [],
        externalTimestampedEntries: [TimestampedStepEntry] = []
    ) {
        self.entries = initialEntries
        self.timestampedAppEntries = timestampedAppEntries
        self.externalTimestampedEntries = externalTimestampedEntries
    }

    nonisolated deinit {}

    func saveSteps(
        _ steps: Double,
        completion: @escaping @MainActor (Bool, String) -> Void
    ) {
        saveSteps(steps, at: Date(), spreadMode: .instant, completion: completion)
    }

    func saveSteps(
        _ steps: Double,
        at date: Date,
        spreadMode: StepSpreadMode,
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
        let chunks = StepBackdateSpread.makeChunks(steps: steps, endingAt: date, mode: spreadMode)
        savedChunks.append(contentsOf: chunks)
        if Calendar.current.isDateInToday(date) {
            entries.append(steps)
        } else {
            for chunk in chunks {
                timestampedAppEntries.append(
                    TimestampedStepEntry(date: chunk.end, steps: chunk.steps, sourceName: "GaitFit"))
            }
        }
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
        fetchTotalSteps(forDay: Date(), requestWritePermission: requestWritePermission, completion: completion)
    }

    func fetchTotalSteps(
        forDay day: Date,
        requestWritePermission: Bool,
        completion: @escaping @MainActor (_ total: Double, _ succeeded: Bool) -> Void
    ) {
        guard isAvailable, !shouldFailRead else {
            completion(0, false)
            return
        }
        let calendar = Calendar.current
        if calendar.isDateInToday(day) {
            let todayStart = calendar.startOfDay(for: Date())
            let appTotal =
                entries.reduce(0, +)
                + timestampedAppEntries.filter { $0.date >= todayStart }.reduce(0) { $0 + $1.steps }
            let externalTotal =
                externalSourceSteps.values.reduce(0, +)
                + externalTimestampedEntries.filter { $0.date >= todayStart }.reduce(0) { $0 + $1.steps }
            completion(appTotal + externalTotal, true)
        } else {
            let dayStart = calendar.startOfDay(for: day)
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)
            let appTotal = timestampedAppEntries.filter { $0.date >= dayStart && $0.date < dayEnd }.reduce(0) {
                $0 + $1.steps
            }
            let externalTotal = externalTimestampedEntries.filter { $0.date >= dayStart && $0.date < dayEnd }.reduce(0)
            {
                $0 + $1.steps
            }
            completion(appTotal + externalTotal, true)
        }
    }

    func fetchTodayStepStats(
        completion: @escaping @MainActor (TodayStepStats) -> Void
    ) {
        guard isAvailable, !shouldFailRead else {
            completion(TodayStepStats(totalSteps: 0, sources: []))
            return
        }
        let todayStart = Calendar.current.startOfDay(for: Date())
        let appTotal =
            entries.reduce(0, +)
            + timestampedAppEntries.filter { $0.date >= todayStart }.reduce(0) { $0 + $1.steps }
        var allSources = externalSourceSteps
        for ext in externalTimestampedEntries where ext.date >= todayStart {
            allSources[ext.sourceName, default: 0] += ext.steps
        }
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
        var timestamped =
            entries.map { TimestampedStepEntry(date: now, steps: $0, sourceName: "GaitFit") }
            + timestampedAppEntries
            + externalTimestampedEntries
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

    func previewAppSteps(
        in range: StepEraseRange,
        completion: @escaping @MainActor (AppStepsRangePreview) -> Void
    ) {
        guard isAvailable, !shouldFailRead else {
            completion(AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: "HealthKit is not available."))
            return
        }
        guard range.isValid else {
            completion(
                AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: L10n.string(.eraseInvalidRange)))
            return
        }

        let now = Date()
        let todayEntries: [TimestampedStepEntry] = entries.map {
            TimestampedStepEntry(date: now, steps: $0, sourceName: "GaitFit")
        }
        let matching = (todayEntries + timestampedAppEntries).filter { range.contains($0.date) }
        let total = matching.reduce(0) { $0 + $1.steps }
        completion(AppStepsRangePreview(entryCount: matching.count, totalSteps: total, errorMessage: nil))
    }

    func eraseAppSteps(
        in range: StepEraseRange,
        completion: @escaping @MainActor (EraseAppStepsOutcome) -> Void
    ) {
        guard isAvailable else {
            completion(
                EraseAppStepsOutcome(
                    success: false,
                    deletedEntryCount: 0,
                    deletedSteps: 0,
                    message: "HealthKit is not available."
                )
            )
            return
        }
        guard range.isValid else {
            completion(
                EraseAppStepsOutcome(
                    success: false,
                    deletedEntryCount: 0,
                    deletedSteps: 0,
                    message: L10n.string(.eraseInvalidRange)
                )
            )
            return
        }

        let now = Date()
        var deletedSteps: Double = 0
        var deletedCount = 0

        if range.contains(now) {
            deletedCount += entries.count
            deletedSteps += entries.reduce(0, +)
            entries.removeAll()
        }

        let matchingHistorical = timestampedAppEntries.filter { range.contains($0.date) }
        deletedCount += matchingHistorical.count
        deletedSteps += matchingHistorical.reduce(0) { $0 + $1.steps }
        timestampedAppEntries.removeAll { range.contains($0.date) }

        guard deletedCount > 0 else {
            completion(
                EraseAppStepsOutcome(
                    success: false,
                    deletedEntryCount: 0,
                    deletedSteps: 0,
                    message: L10n.noAppEntriesInRange(appName: "GaitFit")
                )
            )
            return
        }

        completion(
            EraseAppStepsOutcome(
                success: true,
                deletedEntryCount: deletedCount,
                deletedSteps: deletedSteps,
                message: L10n.erasedStepsToast(steps: Int(deletedSteps.rounded()), entryCount: deletedCount)
            )
        )
    }
}
