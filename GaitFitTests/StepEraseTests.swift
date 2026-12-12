import XCTest

@testable import GaitFit

final class StepEraseTests: XCTestCase {
    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return cal
    }

    func testStepEraseRangeComputesDayMultiDayExactAndPresetsAccurately() throws {
        let cal = utcCalendar
        let reference = try XCTUnwrap(
            cal.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 14, minute: 30))
        )

        let todayRange = StepEraseRange.forPreset(.today, now: reference, calendar: cal)
        XCTAssertTrue(todayRange.isValid)
        XCTAssertTrue(todayRange.overlapsToday(now: reference, calendar: cal))
        XCTAssertEqual(todayRange.start, cal.startOfDay(for: reference))
        XCTAssertEqual(todayRange.end.timeIntervalSince(todayRange.start), 86_400, accuracy: 0.1)

        let yesterdayRange = StepEraseRange.forPreset(.yesterday, now: reference, calendar: cal)
        XCTAssertFalse(yesterdayRange.overlapsToday(now: reference, calendar: cal))
        XCTAssertEqual(yesterdayRange.end, todayRange.start)

        let last7Range = StepEraseRange.forPreset(.last7Days, now: reference, calendar: cal)
        XCTAssertEqual(last7Range.end.timeIntervalSince(last7Range.start), 7 * 86_400, accuracy: 0.1)

        let last30Range = StepEraseRange.forPreset(.last30Days, now: reference, calendar: cal)
        XCTAssertEqual(last30Range.end.timeIntervalSince(last30Range.start), 30 * 86_400, accuracy: 0.1)

        // Swapped start/end days are normalized automatically
        let june10 = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 9)))
        let june12 = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 6, day: 12, hour: 18)))
        let swapped = StepEraseRange.forDays(from: june12, to: june10, calendar: cal)
        XCTAssertEqual(swapped.end.timeIntervalSince(swapped.start), 3 * 86_400, accuracy: 0.1)

        // Exact interval rejects end <= start
        XCTAssertNil(StepEraseRange.forExactInterval(from: reference, to: reference))
        XCTAssertNil(StepEraseRange.forExactInterval(from: reference, to: reference.addingTimeInterval(-60)))
        let validExact = StepEraseRange.forExactInterval(from: reference, to: reference.addingTimeInterval(3_600))
        XCTAssertNotNil(validExact)
    }

    @MainActor
    func testEraseYesterdayPreservesTodayAndExternalSources() async throws {
        let cal = Calendar.current
        let now = Date()
        let todayStart = cal.startOfDay(for: now)
        let yesterdayNoon = try XCTUnwrap(cal.date(byAdding: .hour, value: -12, to: todayStart))
        let threeDaysAgoNoon = try XCTUnwrap(cal.date(byAdding: .day, value: -3, to: yesterdayNoon))

        let store = MockHealthStepStore(
            initialEntries: [1_500],
            timestampedAppEntries: [
                TimestampedStepEntry(date: yesterdayNoon, steps: 2_000, sourceName: "GaitFit"),
                TimestampedStepEntry(date: yesterdayNoon.addingTimeInterval(600), steps: 1_200, sourceName: "GaitFit"),
                TimestampedStepEntry(date: threeDaysAgoNoon, steps: 4_000, sourceName: "GaitFit"),
            ],
            externalTimestampedEntries: [
                TimestampedStepEntry(date: now, steps: 800, sourceName: "iPhone"),
                TimestampedStepEntry(date: yesterdayNoon, steps: 5_000, sourceName: "Apple Watch"),
            ]
        )
        let manager = StepManager(store: store)

        let yesterdayRange = StepEraseRange.forPreset(.yesterday, now: now, calendar: cal)
        let preview = await manager.previewAppSteps(in: yesterdayRange)
        XCTAssertNil(preview.errorMessage)
        XCTAssertEqual(preview.entryCount, 2)
        XCTAssertEqual(preview.totalSteps, 3_200, accuracy: 0.1)

        let outcome = await manager.eraseAppSteps(in: yesterdayRange)
        XCTAssertTrue(outcome.success)
        XCTAssertEqual(outcome.deletedEntryCount, 2)
        XCTAssertEqual(outcome.deletedSteps, 3_200, accuracy: 0.1)

        // Yesterday's GaitFit steps are gone, 3-days-ago GaitFit & Today's GaitFit + External sources remain intact
        let postPreview = await manager.previewAppSteps(in: yesterdayRange)
        XCTAssertTrue(postPreview.isEmpty)
        XCTAssertEqual(store.entries, [1_500])
        XCTAssertEqual(store.timestampedAppEntries.count, 1)
        XCTAssertEqual(store.timestampedAppEntries.first?.steps, 4_000)
        XCTAssertEqual(store.externalTimestampedEntries.count, 2)
        XCTAssertEqual(manager.todaySteps, 2_300, accuracy: 0.1)
    }

    @MainActor
    func testEraseTodayUpdatesTodayTotalWhileKeepingExternalSources() async {
        let cal = Calendar.current
        let now = Date()
        let store = MockHealthStepStore(
            initialEntries: [1_000, 500],
            externalTimestampedEntries: [
                TimestampedStepEntry(date: now, steps: 900, sourceName: "iPhone")
            ]
        )
        let manager = StepManager(store: store)

        let todayRange = StepEraseRange.forPreset(.today, now: now, calendar: cal)
        let preview = await manager.previewAppSteps(in: todayRange)
        XCTAssertEqual(preview.entryCount, 2)
        XCTAssertEqual(preview.totalSteps, 1_500, accuracy: 0.1)

        let outcome = await manager.eraseAppSteps(in: todayRange)
        XCTAssertTrue(outcome.success)
        XCTAssertEqual(outcome.deletedEntryCount, 2)
        XCTAssertEqual(outcome.deletedSteps, 1_500, accuracy: 0.1)

        // Today total refreshed to only iPhone steps (900)
        XCTAssertEqual(manager.todaySteps, 900, accuracy: 0.1)
        XCTAssertEqual(store.externalTimestampedEntries.count, 1)

        // Erasing empty range returns clean non-error failure outcome
        let secondOutcome = await manager.eraseAppSteps(in: todayRange)
        XCTAssertFalse(secondOutcome.success)
        XCTAssertEqual(secondOutcome.deletedEntryCount, 0)
    }
}
