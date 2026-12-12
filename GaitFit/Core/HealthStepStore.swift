import Foundation
import HealthKit

nonisolated struct StepSourceStat: Identifiable, Hashable, Sendable {
    var id: String { name }
    let name: String
    let steps: Double
}

nonisolated struct TodayStepStats: Equatable, Sendable {
    let totalSteps: Double
    let sources: [StepSourceStat]
}

nonisolated struct DeductOutcome: Equatable, Sendable {
    let success: Bool
    let actualDeducted: Double
    let message: String
}

nonisolated struct AppStepsRangePreview: Equatable, Sendable {
    let entryCount: Int
    let totalSteps: Double
    let errorMessage: String?

    var isEmpty: Bool {
        entryCount == 0 || totalSteps <= 0
    }
}

nonisolated struct EraseAppStepsOutcome: Equatable, Sendable {
    let success: Bool
    let deletedEntryCount: Int
    let deletedSteps: Double
    let message: String
}

/// Protocol abstracting HealthKit step persistence so business logic is fully unit-testable.
@MainActor
protocol HealthStepStore: AnyObject {
    var isAvailable: Bool { get }

    func saveSteps(
        _ steps: Double,
        completion: @escaping @MainActor (Bool, String) -> Void
    )

    func saveSteps(
        _ steps: Double,
        at date: Date,
        spreadMode: StepSpreadMode,
        completion: @escaping @MainActor (Bool, String) -> Void
    )

    func deductAppSteps(
        _ stepsToRemove: Double,
        completion: @escaping @MainActor (DeductOutcome) -> Void
    )

    func fetchTodayTotalSteps(
        requestWritePermission: Bool,
        completion: @escaping @MainActor (_ total: Double, _ succeeded: Bool) -> Void
    )

    func fetchTotalSteps(
        forDay day: Date,
        requestWritePermission: Bool,
        completion: @escaping @MainActor (_ total: Double, _ succeeded: Bool) -> Void
    )

    func fetchTodayStepStats(
        completion: @escaping @MainActor (TodayStepStats) -> Void
    )

    func fetchStepAnalytics(
        completion: @escaping @MainActor (StepAnalyticsSnapshot) -> Void
    )

    func previewAppSteps(
        in range: StepEraseRange,
        completion: @escaping @MainActor (AppStepsRangePreview) -> Void
    )

    func eraseAppSteps(
        in range: StepEraseRange,
        completion: @escaping @MainActor (EraseAppStepsOutcome) -> Void
    )
}

/// Production HealthKit-backed store preserving exact GaitFit step-injection semantics.
@MainActor
final class LiveHealthStepStore: HealthStepStore {
    private let healthStore = HKHealthStore()
    private var hasRequestedReadAuth = false
    private var hasRequestedWriteAuth = false

    nonisolated deinit {}

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    private func ensureAuthorization(
        write: Bool,
        stepType: HKQuantityType,
        completion: @escaping @MainActor (Bool, String?) -> Void
    ) {
        let alreadyRequested = write ? hasRequestedWriteAuth : (hasRequestedReadAuth || hasRequestedWriteAuth)
        if alreadyRequested {
            if write && healthStore.authorizationStatus(for: stepType) == .sharingDenied {
                completion(false, L10n.string(.errorHealthKitDenied))
                return
            }
            completion(true, nil)
            return
        }

        let toShare: Set<HKSampleType>? = write ? [stepType] : nil
        healthStore.requestAuthorization(toShare: toShare, read: [stepType]) { success, error in
            let errorMessage = error?.localizedDescription
            Task { @MainActor in
                guard success else {
                    completion(false, errorMessage ?? "Permission denied.")
                    return
                }

                self.hasRequestedReadAuth = true
                if write {
                    self.hasRequestedWriteAuth = true
                }

                if write && self.healthStore.authorizationStatus(for: stepType) == .sharingDenied {
                    completion(false, L10n.string(.errorHealthKitDenied))
                    return
                }
                completion(true, nil)
            }
        }
    }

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
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            completion(false, "HealthKit is not available.")
            return
        }

        ensureAuthorization(write: true, stepType: stepType) { authorized, errorMessage in
            guard authorized else {
                completion(false, errorMessage ?? "Permission denied.")
                return
            }

            let chunks = StepBackdateSpread.makeChunks(steps: steps, endingAt: date, mode: spreadMode)
            let samples = chunks.map { chunk in
                let quantity = HKQuantity(unit: HKUnit.count(), doubleValue: chunk.steps)
                return HKQuantitySample(type: stepType, quantity: quantity, start: chunk.start, end: chunk.end)
            }
            guard !samples.isEmpty else {
                completion(false, StepValidationError.nonPositive.localizedDescription)
                return
            }

            self.healthStore.save(samples) { success, error in
                let errorDesc = error?.localizedDescription
                Task { @MainActor in
                    if success {
                        completion(true, L10n.stepsAdded(Int(steps.rounded())))
                    } else if let errorDesc {
                        completion(false, L10n.errorPrefix(errorDesc))
                    } else {
                        completion(false, L10n.string(.errorHealthKitSaveFailed))
                    }
                }
            }
        }
    }

    func deductAppSteps(
        _ stepsToRemove: Double,
        completion: @escaping @MainActor (DeductOutcome) -> Void
    ) {
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            completion(DeductOutcome(success: false, actualDeducted: 0, message: "HealthKit is not available."))
            return
        }

        ensureAuthorization(write: true, stepType: stepType) { authorized, errorMessage in
            guard authorized else {
                completion(
                    DeductOutcome(
                        success: false,
                        actualDeducted: 0,
                        message: errorMessage ?? "Permission denied."
                    )
                )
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
        completion: @escaping @MainActor (DeductOutcome) -> Void
    ) {
        let sourcePredicate = HKQuery.predicateForObjects(from: HKSource.default())
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        let query = HKSampleQuery(
            sampleType: stepType,
            predicate: sourcePredicate,
            limit: limit,
            sortDescriptors: [sortDescriptor]
        ) { _, results, error in
            let samples = (results as? [HKQuantitySample]) ?? []
            let queryError = error?.localizedDescription

            Task { @MainActor in
                guard queryError == nil else {
                    completion(
                        DeductOutcome(
                            success: false,
                            actualDeducted: 0,
                            message: queryError ?? "Could not find past steps."
                        )
                    )
                    return
                }

                var stepsFound: Double = 0
                var samplesToDelete: [HKQuantitySample] = []

                for sample in samples {
                    if stepsFound >= stepsToRemove { break }
                    samplesToDelete.append(sample)
                    stepsFound += sample.quantity.doubleValue(for: HKUnit.count())
                }

                if allowFallbackExpand && limit != HKObjectQueryNoLimit && samples.count == limit
                    && stepsFound < stepsToRemove
                {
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
                    completion(
                        DeductOutcome(
                            success: false,
                            actualDeducted: 0,
                            message: L10n.noPastEntries(appName: Bundle.main.appName)
                        )
                    )
                    return
                }

                let startDate = lastDeletedSample.startDate
                let endDate = lastDeletedSample.endDate

                self.healthStore.delete(samplesToDelete) { success, deleteError in
                    let deleteErrDesc = deleteError?.localizedDescription
                    Task { @MainActor in
                        guard success else {
                            completion(
                                DeductOutcome(
                                    success: false,
                                    actualDeducted: 0,
                                    message: deleteErrDesc ?? "Failed to deduct steps."
                                )
                            )
                            return
                        }

                        let excessSteps = stepsFound - stepsToRemove
                        if excessSteps > 0.5 {
                            let remainderQuantity = HKQuantity(
                                unit: HKUnit.count(),
                                doubleValue: excessSteps.rounded()
                            )
                            let remainderSample = HKQuantitySample(
                                type: stepType,
                                quantity: remainderQuantity,
                                start: startDate,
                                end: endDate
                            )

                            do {
                                try await self.healthStore.save(remainderSample)
                                completion(
                                    DeductOutcome(
                                        success: true,
                                        actualDeducted: stepsToRemove,
                                        message: L10n.deductedSteps(Int(stepsToRemove.rounded()))
                                    )
                                )
                            } catch {
                                completion(
                                    DeductOutcome(
                                        success: true,
                                        actualDeducted: stepsFound,
                                        message: L10n.deductedSteps(Int(stepsFound.rounded()), approximate: true)
                                    )
                                )
                            }
                        } else {
                            completion(
                                DeductOutcome(
                                    success: true,
                                    actualDeducted: stepsFound,
                                    message: L10n.deductedSteps(Int(stepsFound.rounded()))
                                )
                            )
                        }
                    }
                }
            }
        }
        healthStore.execute(query)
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
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            completion(0, false)
            return
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: day)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            completion(0, false)
            return
        }
        let predicate = HKQuery.predicateForSamples(
            withStart: startOfDay,
            end: endOfDay,
            options: .strictStartDate
        )

        ensureAuthorization(write: requestWritePermission, stepType: stepType) { authorized, _ in
            guard authorized else {
                completion(0, false)
                return
            }

            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, error in
                let total = statistics?.sumQuantity()?.doubleValue(for: .count())
                let succeeded = (statistics != nil && error == nil)
                Task { @MainActor in
                    completion(total ?? 0, succeeded)
                }
            }
            self.healthStore.execute(query)
        }
    }

    func fetchTodayStepStats(
        completion: @escaping @MainActor (TodayStepStats) -> Void
    ) {
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            completion(TodayStepStats(totalSteps: 0, sources: []))
            return
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            completion(TodayStepStats(totalSteps: 0, sources: []))
            return
        }
        let predicate = HKQuery.predicateForSamples(
            withStart: startOfDay,
            end: endOfDay,
            options: .strictStartDate
        )

        ensureAuthorization(write: false, stepType: stepType) { authorized, _ in
            guard authorized else {
                completion(TodayStepStats(totalSteps: 0, sources: []))
                return
            }

            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: [.cumulativeSum, .separateBySource]
            ) { _, statistics, error in
                let deduplicatedTotal = statistics?.sumQuantity()?.doubleValue(for: .count()) ?? 0
                var byName: [String: Double] = [:]
                if error == nil, let sources = statistics?.sources {
                    for source in sources {
                        if let qty = statistics?.sumQuantity(for: source) {
                            let value = qty.doubleValue(for: .count())
                            if value > 0 {
                                byName[source.name, default: 0] += value
                            }
                        }
                    }
                }

                let sortedSources =
                    byName
                    .map { StepSourceStat(name: $0.key, steps: $0.value) }
                    .sorted { $0.steps > $1.steps }

                Task { @MainActor in
                    completion(
                        TodayStepStats(
                            totalSteps: error == nil ? deduplicatedTotal : 0,
                            sources: sortedSources
                        )
                    )
                }
            }
            self.healthStore.execute(query)
        }
    }

    func fetchStepAnalytics(
        completion: @escaping @MainActor (StepAnalyticsSnapshot) -> Void
    ) {
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            completion(.empty)
            return
        }

        ensureAuthorization(write: false, stepType: stepType) { authorized, _ in
            guard authorized else {
                completion(.empty)
                return
            }

            Task { @MainActor in
                let now = Date()
                let calendar = Calendar.current
                let hourWin = StepAnalyticsBuilder.hourlyWindow(now: now, calendar: calendar)
                let minWin = StepAnalyticsBuilder.recentFiveMinuteWindow(now: now, calendar: calendar)
                let weekWin = StepAnalyticsBuilder.sevenDayWindow(now: now, calendar: calendar)

                async let todayStats = self.fetchTodayStepStatsAsync()
                async let hourly = self.fetchCollectionBuckets(
                    stepType: stepType,
                    start: hourWin.start,
                    lastBucketStart: hourWin.lastBucketStart,
                    end: hourWin.end,
                    interval: DateComponents(hour: 1)
                )
                async let recentMinutes = self.fetchCollectionBuckets(
                    stepType: stepType,
                    start: minWin.start,
                    lastBucketStart: minWin.lastBucketStart,
                    end: minWin.end,
                    interval: DateComponents(minute: 5)
                )
                async let weekly = self.fetchCollectionBuckets(
                    stepType: stepType,
                    start: weekWin.start,
                    lastBucketStart: weekWin.lastBucketStart,
                    end: weekWin.end,
                    interval: DateComponents(day: 1)
                )

                let snapshot = await StepAnalyticsSnapshot(
                    todayStats: todayStats,
                    hourlyBuckets: hourly,
                    recentMinuteBuckets: recentMinutes,
                    weeklyBuckets: weekly
                )
                completion(snapshot)
            }
        }
    }

    private func fetchTodayStepStatsAsync() async -> TodayStepStats {
        await withCheckedContinuation { continuation in
            fetchTodayStepStats { stats in
                continuation.resume(returning: stats)
            }
        }
    }

    private func fetchCollectionBuckets(
        stepType: HKQuantityType,
        start: Date,
        lastBucketStart: Date,
        end: Date,
        interval: DateComponents
    ) async -> [StepTimeBucket] {
        await withCheckedContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(
                withStart: start,
                end: end,
                options: .strictStartDate
            )
            let query = HKStatisticsCollectionQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: [.cumulativeSum, .separateBySource],
                anchorDate: start,
                intervalComponents: interval
            )
            query.initialResultsHandler = { _, collection, error in
                var buckets: [StepTimeBucket] = []
                if error == nil, let collection {
                    collection.enumerateStatistics(from: start, to: lastBucketStart) { statistics, _ in
                        let value = statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0
                        var bySource: [String: Double] = [:]
                        if let sources = statistics.sources {
                            for source in sources {
                                if let qty = statistics.sumQuantity(for: source) {
                                    let srcValue = qty.doubleValue(for: .count())
                                    if srcValue > 0 {
                                        bySource[source.name, default: 0] += srcValue
                                    }
                                }
                            }
                        }
                        let slices =
                            bySource
                            .map { StepSourceSlice(sourceName: $0.key, steps: $0.value) }
                            .sorted { lhs, rhs in
                                if lhs.steps == rhs.steps {
                                    return lhs.sourceName < rhs.sourceName
                                }
                                return lhs.steps > rhs.steps
                            }
                        buckets.append(
                            StepTimeBucket(
                                date: statistics.startDate,
                                steps: value,
                                sourceBreakdown: slices
                            )
                        )
                    }
                }
                Task { @MainActor in
                    continuation.resume(returning: buckets)
                }
            }
            self.healthStore.execute(query)
        }
    }

    func previewAppSteps(
        in range: StepEraseRange,
        completion: @escaping @MainActor (AppStepsRangePreview) -> Void
    ) {
        guard range.isValid else {
            completion(
                AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: L10n.string(.eraseInvalidRange)))
            return
        }
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            completion(AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: "HealthKit is not available."))
            return
        }

        ensureAuthorization(write: false, stepType: stepType) { authorized, errorMessage in
            guard authorized else {
                completion(
                    AppStepsRangePreview(
                        entryCount: 0,
                        totalSteps: 0,
                        errorMessage: errorMessage ?? "Permission denied."
                    )
                )
                return
            }

            self.queryAppStepSamples(stepType: stepType, in: range) { samples, queryError in
                if let queryError {
                    completion(AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: queryError))
                    return
                }
                let total = samples.reduce(0.0) { $0 + $1.quantity.doubleValue(for: HKUnit.count()) }
                completion(AppStepsRangePreview(entryCount: samples.count, totalSteps: total, errorMessage: nil))
            }
        }
    }

    func eraseAppSteps(
        in range: StepEraseRange,
        completion: @escaping @MainActor (EraseAppStepsOutcome) -> Void
    ) {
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
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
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

        ensureAuthorization(write: true, stepType: stepType) { authorized, errorMessage in
            guard authorized else {
                completion(
                    EraseAppStepsOutcome(
                        success: false,
                        deletedEntryCount: 0,
                        deletedSteps: 0,
                        message: errorMessage ?? "Permission denied."
                    )
                )
                return
            }

            self.queryAppStepSamples(stepType: stepType, in: range) { samples, queryError in
                if let queryError {
                    completion(
                        EraseAppStepsOutcome(
                            success: false,
                            deletedEntryCount: 0,
                            deletedSteps: 0,
                            message: queryError
                        )
                    )
                    return
                }
                guard !samples.isEmpty else {
                    completion(
                        EraseAppStepsOutcome(
                            success: false,
                            deletedEntryCount: 0,
                            deletedSteps: 0,
                            message: L10n.noAppEntriesInRange(appName: Bundle.main.appName)
                        )
                    )
                    return
                }

                let totalSteps = samples.reduce(0.0) { $0 + $1.quantity.doubleValue(for: HKUnit.count()) }
                let totalCount = samples.count
                self.deleteSamplesInChunks(samples, chunkSize: 500) { success, deleteError in
                    guard success else {
                        completion(
                            EraseAppStepsOutcome(
                                success: false,
                                deletedEntryCount: 0,
                                deletedSteps: 0,
                                message: deleteError ?? "Failed to erase steps."
                            )
                        )
                        return
                    }
                    completion(
                        EraseAppStepsOutcome(
                            success: true,
                            deletedEntryCount: totalCount,
                            deletedSteps: totalSteps,
                            message: L10n.erasedStepsToast(steps: Int(totalSteps.rounded()), entryCount: totalCount)
                        )
                    )
                }
            }
        }
    }

    private func queryAppStepSamples(
        stepType: HKQuantityType,
        in range: StepEraseRange,
        completion: @escaping @MainActor ([HKQuantitySample], String?) -> Void
    ) {
        let sourcePredicate = HKQuery.predicateForObjects(from: HKSource.default())
        let datePredicate = HKQuery.predicateForSamples(
            withStart: range.start,
            end: range.end,
            options: .strictStartDate
        )
        let compoundPredicate = NSCompoundPredicate(andPredicateWithSubpredicates: [sourcePredicate, datePredicate])
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        let query = HKSampleQuery(
            sampleType: stepType,
            predicate: compoundPredicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [sortDescriptor]
        ) { _, results, error in
            let samples = (results as? [HKQuantitySample]) ?? []
            let errorDesc = error?.localizedDescription
            Task { @MainActor in
                completion(samples, errorDesc)
            }
        }
        healthStore.execute(query)
    }

    private func deleteSamplesInChunks(
        _ samples: [HKQuantitySample],
        chunkSize: Int,
        completion: @escaping @MainActor (Bool, String?) -> Void
    ) {
        guard !samples.isEmpty else {
            completion(true, nil)
            return
        }
        let batch = Array(samples.prefix(chunkSize))
        let remaining = Array(samples.dropFirst(chunkSize))
        healthStore.delete(batch) { success, error in
            let errorDesc = error?.localizedDescription
            Task { @MainActor in
                guard success else {
                    completion(false, errorDesc)
                    return
                }
                self.deleteSamplesInChunks(remaining, chunkSize: chunkSize, completion: completion)
            }
        }
    }
}

#if DEBUG
    /// Deterministic in-memory store used exclusively when launching with `--uitesting` for E2E regression tests.
    @MainActor
    final class InMemoryHealthStepStore: HealthStepStore {
        var isAvailable: Bool = true
        private var entries: [TimestampedStepEntry] = []
        private let appSourceName: String

        init(
            initialEntries: [Double] = [],
            historicalAppEntries: [TimestampedStepEntry] = [],
            externalEntries: [TimestampedStepEntry] = [],
            appSourceName: String = "GaitFit",
            now: Date = Date()
        ) {
            self.entries =
                initialEntries.map { TimestampedStepEntry(date: now, steps: $0, sourceName: appSourceName) }
                + historicalAppEntries
                + externalEntries
            self.appSourceName = appSourceName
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
            let chunks = StepBackdateSpread.makeChunks(steps: steps, endingAt: date, mode: spreadMode)
            for chunk in chunks {
                entries.append(TimestampedStepEntry(date: chunk.end, steps: chunk.steps, sourceName: appSourceName))
            }
            completion(true, L10n.stepsAdded(Int(steps.rounded())))
        }

        func deductAppSteps(
            _ stepsToRemove: Double,
            completion: @escaping @MainActor (DeductOutcome) -> Void
        ) {
            let hasAppEntries = entries.contains { $0.sourceName == appSourceName }
            guard hasAppEntries else {
                completion(
                    DeductOutcome(
                        success: false,
                        actualDeducted: 0,
                        message: L10n.noPastEntries(appName: appSourceName)
                    )
                )
                return
            }

            var removed: Double = 0
            var lastDate = Date()
            while removed < stepsToRemove,
                let lastIndex = entries.lastIndex(where: { $0.sourceName == appSourceName })
            {
                let popped = entries.remove(at: lastIndex)
                removed += popped.steps
                lastDate = popped.date
            }

            let excess = removed - stepsToRemove
            if excess > 0.5 {
                entries.append(
                    TimestampedStepEntry(date: lastDate, steps: excess.rounded(), sourceName: appSourceName)
                )
                completion(
                    DeductOutcome(
                        success: true,
                        actualDeducted: stepsToRemove,
                        message: L10n.deductedSteps(Int(stepsToRemove.rounded()))
                    )
                )
            } else {
                completion(
                    DeductOutcome(
                        success: true,
                        actualDeducted: removed,
                        message: L10n.deductedSteps(Int(removed.rounded()))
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
            let calendar = Calendar.current
            let dayStart = calendar.startOfDay(for: day)
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)
            let total = entries.filter { $0.date >= dayStart && $0.date < dayEnd }.reduce(0) { $0 + $1.steps }
            completion(total, true)
        }

        func fetchTodayStepStats(
            completion: @escaping @MainActor (TodayStepStats) -> Void
        ) {
            let todayStart = Calendar.current.startOfDay(for: Date())
            var bySource: [String: Double] = [:]
            for entry in entries where entry.date >= todayStart {
                bySource[entry.sourceName, default: 0] += entry.steps
            }
            let sources =
                bySource
                .filter { $0.value > 0 }
                .map { StepSourceStat(name: $0.key, steps: $0.value) }
                .sorted { $0.steps > $1.steps }
            let total = sources.reduce(0) { $0 + $1.steps }
            completion(TodayStepStats(totalSteps: total, sources: sources))
        }

        func fetchStepAnalytics(
            completion: @escaping @MainActor (StepAnalyticsSnapshot) -> Void
        ) {
            let now = Date()
            let calendar = Calendar.current
            let buckets = StepAnalyticsBuilder.buildBuckets(from: entries, now: now, calendar: calendar)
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
            guard range.isValid else {
                completion(
                    AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: L10n.string(.eraseInvalidRange))
                )
                return
            }
            let matching = entries.filter { $0.sourceName == appSourceName && range.contains($0.date) }
            let total = matching.reduce(0) { $0 + $1.steps }
            completion(AppStepsRangePreview(entryCount: matching.count, totalSteps: total, errorMessage: nil))
        }

        func eraseAppSteps(
            in range: StepEraseRange,
            completion: @escaping @MainActor (EraseAppStepsOutcome) -> Void
        ) {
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
            let matching = entries.filter { $0.sourceName == appSourceName && range.contains($0.date) }
            guard !matching.isEmpty else {
                completion(
                    EraseAppStepsOutcome(
                        success: false,
                        deletedEntryCount: 0,
                        deletedSteps: 0,
                        message: L10n.noAppEntriesInRange(appName: appSourceName)
                    )
                )
                return
            }
            let deletedSteps = matching.reduce(0) { $0 + $1.steps }
            let deletedCount = matching.count
            entries.removeAll { $0.sourceName == appSourceName && range.contains($0.date) }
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
#endif
