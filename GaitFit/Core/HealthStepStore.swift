import Foundation
import HealthKit

struct StepSourceStat: Identifiable, Hashable, Sendable {
    var id: String { name }
    let name: String
    let steps: Double
}

struct TodayStepStats: Equatable, Sendable {
    let totalSteps: Double
    let sources: [StepSourceStat]
}

struct DeductOutcome: Equatable, Sendable {
    let success: Bool
    let actualDeducted: Double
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

    func deductAppSteps(
        _ stepsToRemove: Double,
        completion: @escaping @MainActor (DeductOutcome) -> Void
    )

    func fetchTodayTotalSteps(
        requestWritePermission: Bool,
        completion: @escaping @MainActor (_ total: Double, _ succeeded: Bool) -> Void
    )

    func fetchTodayStepStats(
        completion: @escaping @MainActor (TodayStepStats) -> Void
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
                completion(
                    false,
                    L10n.tr(
                        "HealthKit write permission is denied. Enable it in Settings > Health > Data Access.",
                        zhHant: "健康寫入權限已遭拒絕。請至「設定 > 健康 > 資料存取權」開啟。"
                    )
                )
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
                    completion(
                        false,
                        L10n.tr(
                            "HealthKit write permission is denied. Enable it in Settings > Health > Data Access.",
                            zhHant: "健康寫入權限已遭拒絕。請至「設定 > 健康 > 資料存取權」開啟。"
                        )
                    )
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

            let quantity = HKQuantity(unit: HKUnit.count(), doubleValue: steps)
            let now = Date()
            let sample = HKQuantitySample(type: stepType, quantity: quantity, start: now, end: now)

            self.healthStore.save(sample) { success, error in
                let errorDesc = error?.localizedDescription
                Task { @MainActor in
                    if success {
                        let count = Int(steps.rounded()).formatted(.number)
                        completion(true, L10n.tr("\(count) steps added", zhHant: "已新增 \(count) 步"))
                    } else if let errorDesc {
                        completion(false, L10n.tr("Error: \(errorDesc)", zhHant: "錯誤：\(errorDesc)"))
                    } else {
                        completion(
                            false,
                            L10n.tr("Failed to save steps to HealthKit.", zhHant: "無法將步數儲存至 Apple 健康。")
                        )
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
                            message: L10n.tr(
                                "No past \(Bundle.main.appName) entries found to delete.",
                                zhHant: "找不到先前由 \(Bundle.main.appName) 紀錄的步數可扣除。"
                            )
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
                                        message: L10n.tr(
                                            "Deducted \(Int(stepsToRemove.rounded()).formatted(.number)) steps",
                                            zhHant: "已扣除 \(Int(stepsToRemove.rounded()).formatted(.number)) 步"
                                        )
                                    )
                                )
                            } catch {
                                completion(
                                    DeductOutcome(
                                        success: true,
                                        actualDeducted: stepsFound,
                                        message: L10n.tr(
                                            "Deducted ~\(Int(stepsFound.rounded()).formatted(.number)) steps",
                                            zhHant: "已扣除約 \(Int(stepsFound.rounded()).formatted(.number)) 步"
                                        )
                                    )
                                )
                            }
                        } else {
                            completion(
                                DeductOutcome(
                                    success: true,
                                    actualDeducted: stepsFound,
                                    message: L10n.tr(
                                        "Deducted \(Int(stepsFound.rounded()).formatted(.number)) steps",
                                        zhHant: "已扣除 \(Int(stepsFound.rounded()).formatted(.number)) 步"
                                    )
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
        guard isAvailable,
            let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)
        else {
            completion(0, false)
            return
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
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
}

#if DEBUG
    /// Deterministic in-memory store used exclusively when launching with `--uitesting` for E2E regression tests.
    @MainActor
    final class InMemoryHealthStepStore: HealthStepStore {
        var isAvailable: Bool = true
        private var entries: [Double] = []
        private let appSourceName: String

        init(initialEntries: [Double] = [], appSourceName: String = "GaitFit") {
            self.entries = initialEntries
            self.appSourceName = appSourceName
        }

        nonisolated deinit {}

        func saveSteps(
            _ steps: Double,
            completion: @escaping @MainActor (Bool, String) -> Void
        ) {
            entries.append(steps)
            let count = Int(steps.rounded()).formatted(.number)
            completion(true, L10n.tr("\(count) steps added", zhHant: "已新增 \(count) 步"))
        }

        func deductAppSteps(
            _ stepsToRemove: Double,
            completion: @escaping @MainActor (DeductOutcome) -> Void
        ) {
            guard !entries.isEmpty else {
                completion(
                    DeductOutcome(
                        success: false,
                        actualDeducted: 0,
                        message: L10n.tr(
                            "No past \(appSourceName) entries found to delete.",
                            zhHant: "找不到先前由 \(appSourceName) 紀錄的步數可扣除。"
                        )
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
                let count = Int(stepsToRemove.rounded()).formatted(.number)
                completion(
                    DeductOutcome(
                        success: true,
                        actualDeducted: stepsToRemove,
                        message: L10n.tr("Deducted \(count) steps", zhHant: "已扣除 \(count) 步")
                    )
                )
            } else {
                let count = Int(removed.rounded()).formatted(.number)
                completion(
                    DeductOutcome(
                        success: true,
                        actualDeducted: removed,
                        message: L10n.tr("Deducted \(count) steps", zhHant: "已扣除 \(count) 步")
                    )
                )
            }
        }

        func fetchTodayTotalSteps(
            requestWritePermission: Bool,
            completion: @escaping @MainActor (_ total: Double, _ succeeded: Bool) -> Void
        ) {
            completion(entries.reduce(0, +), true)
        }

        func fetchTodayStepStats(
            completion: @escaping @MainActor (TodayStepStats) -> Void
        ) {
            let total = entries.reduce(0, +)
            let sources = total > 0 ? [StepSourceStat(name: appSourceName, steps: total)] : []
            completion(TodayStepStats(totalSteps: total, sources: sources))
        }
    }
#endif
