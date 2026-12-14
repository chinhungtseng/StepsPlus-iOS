import XCTest

@testable import GaitFit

final class AutoWalkManagerTests: XCTestCase {
    @MainActor
    private final class TestClock {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
    }

    @MainActor
    private func makeFixture(variance: Double = 1.0) -> (
        suiteName: String,
        defaults: UserDefaults,
        store: MockHealthStepStore,
        clock: TestClock,
        makeManager: () -> AutoWalkManager
    ) {
        let suiteName = "com.test.GaitFit.AutoWalkTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.set(false, forKey: AppSettingsKey.humanizeData)
        defaults.set(false, forKey: AppSettingsKey.enableDailyLimit)
        let store = MockHealthStepStore()
        let clock = TestClock()

        let makeManager: () -> AutoWalkManager = {
            let stepManager = StepManager(
                store: store,
                defaults: defaults,
                nowProvider: { clock.now }
            )
            return AutoWalkManager(
                stepManager: stepManager,
                defaults: defaults,
                nowProvider: { clock.now },
                varianceProvider: { variance },
                idleTimerControlEnabled: false,
                liveActivityEnabled: false,
                notificationsEnabled: false,
                scheduleTimersAutomatically: false
            )
        }

        return (suiteName, defaults, store, clock, makeManager)
    }

    @MainActor
    func testWalkCompletesWithExactTargetTotalAndClearsCheckpoints() {
        let fixture = makeFixture(variance: 1.15)
        defer { fixture.defaults.removePersistentDomain(forName: fixture.suiteName) }

        fixture.defaults.set(true, forKey: AppSettingsKey.humanizeData)
        let manager = fixture.makeManager()

        manager.minutesString = "1"
        manager.stepsPerMinuteString = "120"
        manager.startWalk()

        XCTAssertTrue(manager.isRunning)
        XCTAssertEqual(manager.targetTotalSteps, 120)
        XCTAssertTrue(fixture.defaults.bool(forKey: AutoWalkManager.StorageKey.isRunning))

        for _ in 0..<6 {
            fixture.clock.now = fixture.clock.now.addingTimeInterval(10)
            manager.handleTick()
        }

        XCTAssertFalse(manager.isRunning)
        XCTAssertFalse(fixture.defaults.bool(forKey: AutoWalkManager.StorageKey.isRunning))
        let totalSaved = fixture.store.savedBatches.reduce(0, +)
        XCTAssertEqual(totalSaved, 120, accuracy: 0.01)
    }

    @MainActor
    func testPauseAndResumeAreDriftFree() {
        let fixture = makeFixture()
        defer { fixture.defaults.removePersistentDomain(forName: fixture.suiteName) }

        let manager = fixture.makeManager()
        manager.minutesString = "2"
        manager.stepsPerMinuteString = "60"
        manager.startWalk()

        fixture.clock.now = fixture.clock.now.addingTimeInterval(30)
        manager.handleTick()
        XCTAssertEqual(manager.timeRemaining, 90, accuracy: 0.01)

        manager.togglePause()
        XCTAssertTrue(manager.isPaused)
        fixture.clock.now = fixture.clock.now.addingTimeInterval(600)
        manager.handleTick()
        XCTAssertEqual(manager.timeRemaining, 90, accuracy: 0.01)

        manager.togglePause()
        XCTAssertFalse(manager.isPaused)
        fixture.clock.now = fixture.clock.now.addingTimeInterval(20)
        manager.handleTick()
        XCTAssertEqual(manager.timeRemaining, 70, accuracy: 0.01)

        let saved = manager.stopWalk()
        XCTAssertEqual(saved, 50)
        XCTAssertFalse(manager.isRunning)
    }

    @MainActor
    func testRestoreSessionRecoversPausedAndIgnoresRepeatedCalls() {
        let fixture = makeFixture()
        defer { fixture.defaults.removePersistentDomain(forName: fixture.suiteName) }

        let first = fixture.makeManager()
        first.minutesString = "10"
        first.stepsPerMinuteString = "100"
        first.startWalk()

        fixture.clock.now = fixture.clock.now.addingTimeInterval(20)
        first.handleTick()

        let restored = fixture.makeManager()
        restored.restoreSessionIfNeeded()

        XCTAssertTrue(restored.isRunning)
        XCTAssertTrue(restored.isPaused)
        XCTAssertEqual(restored.timeRemaining, 580, accuracy: 0.01)
        XCTAssertEqual(restored.targetTotalSteps, 1_000)

        restored.togglePause()
        XCTAssertFalse(restored.isPaused)
        restored.restoreSessionIfNeeded()
        XCTAssertFalse(restored.isPaused)
    }

    @MainActor
    func testThresholdWarningPausesWalkAndResumeContinues() {
        let fixture = makeFixture()
        defer { fixture.defaults.removePersistentDomain(forName: fixture.suiteName) }

        fixture.defaults.set(true, forKey: AppSettingsKey.enableDailyLimit)
        fixture.defaults.set(10_000, forKey: AppSettingsKey.dailyStepLimit)
        fixture.defaults.set(true, forKey: AppSettingsKey.enableThresholdAlert)
        fixture.defaults.set(80, forKey: AppSettingsKey.thresholdPercentage)
        fixture.store.entries = [7_990]

        let manager = fixture.makeManager()
        manager.minutesString = "1"
        manager.stepsPerMinuteString = "120"
        manager.startWalk()

        fixture.clock.now = fixture.clock.now.addingTimeInterval(10)
        manager.handleTick()

        XCTAssertTrue(manager.isRunning)
        XCTAssertTrue(manager.isPaused)
        XCTAssertTrue(manager.showWarningAlert)

        manager.resumeFromWarning()
        XCTAssertFalse(manager.isPaused)
    }

    @MainActor
    func testFormattedTimeHandlesNegativeAndInfiniteSafely() {
        let fixture = makeFixture()
        defer { fixture.defaults.removePersistentDomain(forName: fixture.suiteName) }

        let manager = fixture.makeManager()
        XCTAssertEqual(manager.formattedTime(0), "00:00")
        XCTAssertEqual(manager.formattedTime(-5), "00:00")
        XCTAssertEqual(manager.formattedTime(.nan), "00:00")
        XCTAssertEqual(manager.formattedTime(.infinity), "00:00")
        XCTAssertEqual(manager.formattedTime(125), "02:05")
    }

    @MainActor
    func testSceneDidBecomeActiveCatchesUpElapsedWallClockTime() {
        let fixture = makeFixture()
        defer { fixture.defaults.removePersistentDomain(forName: fixture.suiteName) }

        let manager = fixture.makeManager()
        manager.minutesString = "1"
        manager.stepsPerMinuteString = "120"
        manager.startWalk()

        // Simulate app being backgrounded for 30s without intermediate timer ticks
        fixture.clock.now = fixture.clock.now.addingTimeInterval(30)
        manager.handleSceneDidBecomeActive()

        XCTAssertTrue(manager.isRunning)
        XCTAssertEqual(manager.timeRemaining, 30, accuracy: 0.01)
        XCTAssertEqual(fixture.store.savedBatches.reduce(0, +), 60, accuracy: 0.01)

        // Simulate remaining 30s passing before foreground return
        fixture.clock.now = fixture.clock.now.addingTimeInterval(30)
        manager.handleSceneDidBecomeActive()

        XCTAssertFalse(manager.isRunning)
        XCTAssertEqual(fixture.store.savedBatches.reduce(0, +), 120, accuracy: 0.01)
    }
}
