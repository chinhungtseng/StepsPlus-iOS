import XCTest

@testable import GaitFit

final class BackdateStepInjectionTests: XCTestCase {
    func testStepBackdateSpreadInstantAndNaturalWalkReconcileExactTotals() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let endDate = try XCTUnwrap(
            cal.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 18, minute: 30))
        )

        let instant = StepBackdateSpread.makeChunks(steps: 2_500, endingAt: endDate, mode: .instant, calendar: cal)
        XCTAssertEqual(instant.count, 1)
        XCTAssertEqual(instant[0].start, endDate)
        XCTAssertEqual(instant[0].end, endDate)
        XCTAssertEqual(instant[0].steps, 2_500)

        let natural = StepBackdateSpread.makeChunks(steps: 2_500, endingAt: endDate, mode: .naturalWalk, calendar: cal)
        XCTAssertGreaterThan(natural.count, 1)
        XCTAssertEqual(natural.reduce(0) { $0 + Int($1.steps) }, 2_500)
        XCTAssertEqual(natural.last?.end, endDate)
        let dayStart = cal.startOfDay(for: endDate)
        for chunk in natural {
            XCTAssertGreaterThanOrEqual(chunk.start, dayStart)
            XCTAssertLessThanOrEqual(chunk.end, endDate)
            XCTAssertGreaterThan(chunk.steps, 0)
        }

        // Right after midnight gracefully stays inside the same calendar day
        let justAfterMidnight = try XCTUnwrap(
            cal.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 0, minute: 0, second: 20))
        )
        let midnightChunks = StepBackdateSpread.makeChunks(
            steps: 1_000,
            endingAt: justAfterMidnight,
            mode: .naturalWalk,
            calendar: cal
        )
        XCTAssertEqual(midnightChunks.reduce(0) { $0 + Int($1.steps) }, 1_000)
        XCTAssertGreaterThanOrEqual(midnightChunks[0].start, dayStart)
    }

    @MainActor
    func testInjectSafelyRejectsFutureTimestamps() async {
        let suiteName = "com.test.GaitFit.BackdateFuture.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let now = Date()
        let store = MockHealthStepStore()
        let manager = StepManager(store: store, defaults: defaults, nowProvider: { now })

        let futureDate = now.addingTimeInterval(3_600)
        let result = await manager.injectSafely(steps: 1_000, at: futureDate)
        XCTAssertFalse(result.success)
        XCTAssertTrue(store.savedBatches.isEmpty)
        XCTAssertEqual(result.message, L10n.string(.errorFutureDate, language: .english))
    }

    @MainActor
    func testBackdateEnforcesTargetDayDailyLimitAndPreservesTodayCounter() async throws {
        let suiteName = "com.test.GaitFit.BackdatePerDayLimit.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(true, forKey: AppSettingsKey.enableDailyLimit)
        defaults.set(25_000, forKey: AppSettingsKey.dailyStepLimit)

        let cal = Calendar.current
        let now = Date()
        let threeDaysAgo = try XCTUnwrap(cal.date(byAdding: .day, value: -3, to: now))
        let fiveDaysAgo = try XCTUnwrap(cal.date(byAdding: .day, value: -5, to: now))

        // Today is FULL (25,000), 3 days ago has 2,000, 5 days ago is nearly full (24,500)
        let store = MockHealthStepStore(
            initialEntries: [25_000],
            timestampedAppEntries: [
                TimestampedStepEntry(date: threeDaysAgo, steps: 2_000, sourceName: "GaitFit"),
                TimestampedStepEntry(date: fiveDaysAgo, steps: 24_500, sourceName: "GaitFit"),
            ]
        )
        let manager = StepManager(store: store, defaults: defaults, calendar: cal, nowProvider: { now })
        await manager.refreshTodayTotalAsync()
        XCTAssertEqual(manager.todaySteps, 25_000, accuracy: 0.1)

        // Injecting 5,000 into 3 days ago MUST succeed even though Today is full, and MUST NOT inflate todaySteps
        let pastResult = await manager.injectSafely(steps: 5_000, at: threeDaysAgo, spreadMode: .naturalWalk)
        XCTAssertTrue(pastResult.success)
        XCTAssertEqual(manager.todaySteps, 25_000, accuracy: 0.1)
        XCTAssertGreaterThan(store.savedChunks.count, 1)
        XCTAssertEqual(store.savedChunks.reduce(0) { $0 + Int($1.steps) }, 5_000)

        // Injecting 1,000 into 5 days ago (already at 24,500) MUST fail against that day's 25,000 limit
        let blockedResult = await manager.injectSafely(steps: 1_000, at: fiveDaysAgo)
        XCTAssertFalse(blockedResult.success)
        XCTAssertTrue(blockedResult.message?.contains("Daily Limit Reached") == true)
    }

    @MainActor
    func testInjectEarlierTodayUpdatesTodayCounter() async {
        let suiteName = "com.test.GaitFit.BackdateEarlierToday.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let cal = Calendar.current
        let now = Date()
        let startOfToday = cal.startOfDay(for: now)
        let earlierToday = max(startOfToday, now.addingTimeInterval(-1_800))

        let store = MockHealthStepStore(initialEntries: [1_000])
        let manager = StepManager(store: store, defaults: defaults, calendar: cal, nowProvider: { now })
        await manager.refreshTodayTotalAsync()
        XCTAssertEqual(manager.todaySteps, 1_000, accuracy: 0.1)

        let result = await manager.injectSafely(steps: 500, at: earlierToday)
        XCTAssertTrue(result.success)
        XCTAssertEqual(manager.todaySteps, 1_500, accuracy: 0.1)
    }
}
