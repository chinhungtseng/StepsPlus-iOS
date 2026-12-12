import XCTest

@testable import GaitFit

final class StepAnalyticsTests: XCTestCase {
    private func fixedDate(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let comps = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: 0)
        return calendar.date(from: comps) ?? Date()
    }

    func testBuildBucketsProducesExactCountsAndAggregatesBySource() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current

        let now = fixedDate(year: 2026, month: 12, day: 12, hour: 12, minute: 23)
        let entries: [TimestampedStepEntry] = [
            // Today at 09:15 (iPhone morning walk)
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 12, hour: 9, minute: 15),
                steps: 2_000,
                sourceName: "iPhone"
            ),
            // Today at 12:10 (GaitFit) and 12:12 (Apple Watch) in same 5-min bucket & hour
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 12, hour: 12, minute: 10),
                steps: 600,
                sourceName: "GaitFit"
            ),
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 12, hour: 12, minute: 12),
                steps: 400,
                sourceName: "Apple Watch"
            ),
            // 2 days ago (included in 7-day buckets, excluded from today hourly)
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 10, hour: 15, minute: 0),
                steps: 4_000,
                sourceName: "GaitFit"
            ),
            // 10 days ago (outside 7-day window)
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 2, hour: 10, minute: 0),
                steps: 9_000,
                sourceName: "GaitFit"
            ),
        ]

        let result = StepAnalyticsBuilder.buildBuckets(from: entries, now: now, calendar: calendar)

        XCTAssertEqual(result.hourly.count, 24)
        XCTAssertEqual(result.recentMinutes.count, 12)
        XCTAssertEqual(result.weekly.count, 7)

        // Hour 9 has 2,000 from iPhone; hour 12 has 600 GaitFit + 400 Apple Watch = 1,000
        XCTAssertEqual(result.hourly[9].steps, 2_000)
        XCTAssertEqual(result.hourly[9].sourceBreakdown, [StepSourceSlice(sourceName: "iPhone", steps: 2_000)])
        XCTAssertEqual(result.hourly[12].steps, 1_000)
        XCTAssertEqual(
            result.hourly[12].sourceBreakdown,
            [
                StepSourceSlice(sourceName: "GaitFit", steps: 600),
                StepSourceSlice(sourceName: "Apple Watch", steps: 400),
            ]
        )

        // Recent 60 min: 12:10 bucket has both GaitFit and Apple Watch slices
        let targetMinDate = fixedDate(year: 2026, month: 12, day: 12, hour: 12, minute: 10)
        let matchingMinBucket = result.recentMinutes.first { $0.date == targetMinDate }
        XCTAssertEqual(matchingMinBucket?.steps, 1_000)
        XCTAssertEqual(matchingMinBucket?.sourceBreakdown.count, 2)

        // Weekly: today (last bucket) = 3,000; Dec 10 (index 4) = 4,000; Dec 2 excluded
        XCTAssertEqual(result.weekly.last?.steps, 3_000)
        XCTAssertEqual(result.weekly[4].steps, 4_000)
        XCTAssertEqual(result.weekly.reduce(0) { $0 + $1.steps }, 7_000)
    }

    func testSnapshotSourceOrderingStackedSegmentsAndFiltering() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current

        let now = fixedDate(year: 2026, month: 12, day: 12, hour: 14, minute: 30)
        let entries: [TimestampedStepEntry] = [
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 12, hour: 8, minute: 0),
                steps: 1_000,
                sourceName: "iPhone"
            ),
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 12, hour: 11, minute: 30),
                steps: 3_500,
                sourceName: "GaitFit"
            ),
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 12, hour: 11, minute: 45),
                steps: 500,
                sourceName: "Apple Watch"
            ),
            TimestampedStepEntry(
                date: fixedDate(year: 2026, month: 12, day: 11, hour: 10, minute: 0),
                steps: 2_000,
                sourceName: "iPhone"
            ),
        ]

        let buckets = StepAnalyticsBuilder.buildBuckets(from: entries, now: now, calendar: calendar)
        let snapshot = StepAnalyticsSnapshot(
            todayStats: TodayStepStats(
                totalSteps: 5_000,
                sources: [
                    StepSourceStat(name: "GaitFit", steps: 3_500),
                    StepSourceStat(name: "iPhone", steps: 1_000),
                    StepSourceStat(name: "Apple Watch", steps: 500),
                ]
            ),
            hourlyBuckets: buckets.hourly,
            recentMinuteBuckets: buckets.recentMinutes,
            weeklyBuckets: buckets.weekly
        )

        XCTAssertEqual(snapshot.orderedSources(for: .hourly), ["GaitFit", "iPhone", "Apple Watch"])
        XCTAssertEqual(snapshot.stackedSegments(for: .hourly).count, 3)

        let iPhoneOnly = snapshot.stackedSegments(for: .hourly, filteredSource: "iPhone")
        XCTAssertEqual(iPhoneOnly.count, 1)
        XCTAssertEqual(iPhoneOnly.first?.steps, 1_000)

        XCTAssertEqual(snapshot.activeHoursCount, 2)
        XCTAssertEqual(snapshot.peakHourBucket?.steps, 4_000)
        XCTAssertEqual(snapshot.weeklyAverageSteps, 1_000)
        XCTAssertEqual(snapshot.weeklyAverageSteps(forSource: "GaitFit"), 500)
        XCTAssertEqual(snapshot.todayEstimatedDistanceKm, 3.8, accuracy: 0.01)
        XCTAssertEqual(snapshot.todayEstimatedCalories, 200)

        let cumulative = snapshot.cumulativeTodayPoints(now: now, calendar: calendar)
        XCTAssertEqual(cumulative.count, 15)
        XCTAssertEqual(cumulative[8].steps, 1_000)
        XCTAssertEqual(cumulative[11].steps, 5_000)
        XCTAssertEqual(cumulative.last?.steps, 5_000)
    }

    @MainActor
    func testStepManagerFetchStepAnalyticsIntegratesWithMultiSourceInMemoryStore() async {
        let suiteName = "com.test.GaitFit.AnalyticsManager.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let now = Date()
        let store = InMemoryHealthStepStore(
            initialEntries: [1_500],
            externalEntries: [TimestampedStepEntry(date: now, steps: 800, sourceName: "iPhone")],
            now: now
        )
        let manager = StepManager(store: store, defaults: defaults)

        let snapshot = await manager.fetchStepAnalytics()
        XCTAssertEqual(snapshot.todayStats.totalSteps, 2_300)
        XCTAssertEqual(snapshot.orderedSources(for: .hourly), ["GaitFit", "iPhone"])
        XCTAssertEqual(snapshot.hourlyBuckets.count, 24)
        XCTAssertEqual(snapshot.recentMinuteBuckets.count, 12)
        XCTAssertEqual(snapshot.weeklyBuckets.count, 7)
        XCTAssertEqual(snapshot.activeHoursCount, 1)
    }
}
