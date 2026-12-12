import XCTest

@testable import GaitFit

final class StepManagerTests: XCTestCase {
    @MainActor
    private func makeIsolatedContext() -> (
        suiteName: String,
        defaults: UserDefaults,
        store: MockHealthStepStore
    ) {
        let suiteName = "com.test.GaitFit.StepManagerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        return (suiteName, defaults, MockHealthStepStore())
    }

    @MainActor
    func testInjectSafelyEnforcesDefaultDailyLimitOnFreshInstall() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.store.entries = [24_500]
        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        let result = await manager.injectSafely(steps: 1_000)
        XCTAssertFalse(result.success)
        XCTAssertTrue(result.message?.contains("500") == true)
        XCTAssertTrue(ctx.store.savedBatches.isEmpty)
    }

    @MainActor
    func testInjectSafelySucceedsWhenDailyLimitDisabled() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.defaults.set(false, forKey: AppSettingsKey.enableDailyLimit)
        ctx.store.entries = [30_000]
        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        let result = await manager.injectSafely(steps: 5_000)
        XCTAssertTrue(result.success)
        XCTAssertEqual(ctx.store.savedBatches, [5_000])
    }

    @MainActor
    func testInjectSafelyTriggersApproachWarningOnlyWhenCrossingBoundary() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.defaults.set(true, forKey: AppSettingsKey.enableDailyLimit)
        ctx.defaults.set(10_000, forKey: AppSettingsKey.dailyStepLimit)
        ctx.defaults.set(true, forKey: AppSettingsKey.enableThresholdAlert)
        ctx.defaults.set(80, forKey: AppSettingsKey.thresholdPercentage)

        ctx.store.entries = [7_500]
        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        let crossingResult = await manager.injectSafely(steps: 1_000)
        XCTAssertTrue(crossingResult.success)
        XCTAssertNotNil(crossingResult.warning)

        let afterResult = await manager.injectSafely(steps: 500)
        XCTAssertTrue(afterResult.success)
        XCTAssertNil(afterResult.warning)
    }

    @MainActor
    func testInjectSafelyUsesCachedTodayStepsWhenDeviceLocked() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.defaults.set(true, forKey: AppSettingsKey.enableDailyLimit)
        ctx.defaults.set(10_000, forKey: AppSettingsKey.dailyStepLimit)

        ctx.store.entries = [9_500]
        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        await manager.refreshTodayTotalAsync()
        XCTAssertEqual(manager.todaySteps, 9_500)

        ctx.store.shouldFailRead = true
        let blocked = await manager.injectSafely(steps: 1_000)
        XCTAssertFalse(blocked.success)
        XCTAssertTrue(blocked.message?.contains("Daily Limit Reached") == true)
    }

    @MainActor
    func testInjectRejectsNonPositiveAndOverCapValues() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        let zero = await manager.injectSafely(steps: 0)
        XCTAssertFalse(zero.success)

        let negative = await manager.injectSafely(steps: -100)
        XCTAssertFalse(negative.success)

        let nan = await manager.injectSafely(steps: .nan)
        XCTAssertFalse(nan.success)

        let huge = await manager.injectSafely(steps: 60_000)
        XCTAssertFalse(huge.success)
    }

    @MainActor
    func testInjectSafelyRespectsConfigurableSingleInjectionCap() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.defaults.set(false, forKey: AppSettingsKey.enableDailyLimit)
        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        // Default cap is 50,000
        let blocked = await manager.injectSafely(steps: 75_000)
        XCTAssertFalse(blocked.success)
        XCTAssertTrue(blocked.message?.contains("50,000") == true)

        // Raising configurable cap allows 75,000
        ctx.defaults.set(100_000, forKey: AppSettingsKey.maxSingleInjection)
        let allowed = await manager.injectSafely(steps: 75_000)
        XCTAssertTrue(allowed.success)
        XCTAssertEqual(ctx.store.savedBatches, [75_000])
    }

    @MainActor
    func testDeductPreservesExcessRemainderAccurately() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.store.entries = [10_000]
        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        let outcome: (Bool, String) = await withCheckedContinuation { continuation in
            manager.deduct(stepsToRemove: 1_500) { success, message in
                continuation.resume(returning: (success, message))
            }
        }
        XCTAssertTrue(outcome.0)
        XCTAssertTrue(outcome.1.contains("1,500"))
        XCTAssertEqual(ctx.store.entries, [8_500])
    }

    @MainActor
    func testDeductFailsCleanlyWhenNoEntriesExist() async {
        let ctx = makeIsolatedContext()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let manager = StepManager(store: ctx.store, defaults: ctx.defaults)

        let outcome: (Bool, String) = await withCheckedContinuation { continuation in
            manager.deduct(stepsToRemove: 500) { success, message in
                continuation.resume(returning: (success, message))
            }
        }
        XCTAssertFalse(outcome.0)
        XCTAssertTrue(outcome.1.contains("No past"))
    }

    func testAppSettingsReaderClampsCorruptedValues() {
        let suiteName = "com.test.GaitFit.SettingsClamp.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(-500, forKey: AppSettingsKey.dailyStepLimit)
        defaults.set(999, forKey: AppSettingsKey.thresholdPercentage)
        defaults.set(0, forKey: AppSettingsKey.liveActivityInterval)

        let lowSettings = AppSettingsReader.load(from: defaults)
        XCTAssertEqual(lowSettings.dailyStepLimit, 1_000)
        XCTAssertEqual(lowSettings.thresholdPercentage, 95)
        XCTAssertEqual(lowSettings.liveActivityInterval, 1)

        defaults.set(999_999, forKey: AppSettingsKey.dailyStepLimit)
        let highSettings = AppSettingsReader.load(from: defaults)
        XCTAssertEqual(highSettings.dailyStepLimit, 500_000)
    }

    func testParseCustomDailyStepLimitHandlesFormattingAndClamping() {
        XCTAssertEqual(AppSettingsBounds.parseCustomDailyStepLimit("12,500"), 12_500)
        XCTAssertEqual(AppSettingsBounds.parseCustomDailyStepLimit("250 000"), 250_000)
        XCTAssertEqual(AppSettingsBounds.parseCustomDailyStepLimit("500"), 1_000)
        XCTAssertEqual(AppSettingsBounds.parseCustomDailyStepLimit("900000"), 500_000)
        XCTAssertNil(AppSettingsBounds.parseCustomDailyStepLimit(""))
        XCTAssertNil(AppSettingsBounds.parseCustomDailyStepLimit("-100"))
        XCTAssertNil(AppSettingsBounds.parseCustomDailyStepLimit("abc"))
    }
}
