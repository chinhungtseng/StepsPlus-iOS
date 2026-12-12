import Foundation

nonisolated enum StatsTimeGranularity: String, CaseIterable, Identifiable, Sendable {
    case hourly
    case lastHourMinutes
    case sevenDays

    var id: String { rawValue }
}

nonisolated struct StepSourceSlice: Identifiable, Equatable, Sendable {
    let sourceName: String
    let steps: Double

    var id: String { sourceName }
}

nonisolated struct StepStackedSegment: Identifiable, Equatable, Sendable {
    let date: Date
    let sourceName: String
    let steps: Double

    var id: String { "\(date.timeIntervalSince1970)-\(sourceName)" }
}

nonisolated struct StepTimeBucket: Identifiable, Equatable, Sendable {
    let date: Date
    let steps: Double
    let sourceBreakdown: [StepSourceSlice]

    var id: Date { date }

    init(date: Date, steps: Double, sourceBreakdown: [StepSourceSlice] = []) {
        self.date = date
        self.steps = steps
        self.sourceBreakdown = sourceBreakdown
    }

    func steps(forSource sourceName: String?) -> Double {
        guard let sourceName else { return steps }
        return sourceBreakdown.first { $0.sourceName == sourceName }?.steps ?? 0
    }
}

nonisolated struct StepAnalyticsSnapshot: Equatable, Sendable {
    let todayStats: TodayStepStats
    let hourlyBuckets: [StepTimeBucket]
    let recentMinuteBuckets: [StepTimeBucket]
    let weeklyBuckets: [StepTimeBucket]

    static let empty = StepAnalyticsSnapshot(
        todayStats: TodayStepStats(totalSteps: 0, sources: []),
        hourlyBuckets: [],
        recentMinuteBuckets: [],
        weeklyBuckets: []
    )

    func buckets(for granularity: StatsTimeGranularity) -> [StepTimeBucket] {
        switch granularity {
        case .hourly:
            return hourlyBuckets
        case .lastHourMinutes:
            return recentMinuteBuckets
        case .sevenDays:
            return weeklyBuckets
        }
    }

    /// Returns unique source names present in `granularity`, ordered by total logged steps descending.
    func orderedSources(for granularity: StatsTimeGranularity) -> [String] {
        var totals: [String: Double] = [:]
        for bucket in buckets(for: granularity) {
            for slice in bucket.sourceBreakdown where slice.steps > 0 {
                totals[slice.sourceName, default: 0] += slice.steps
            }
        }
        return
            totals
            .sorted { lhs, rhs in
                if lhs.value == rhs.value {
                    return lhs.key < rhs.key
                }
                return lhs.value > rhs.value
            }
            .map(\.key)
    }

    /// Flattens time buckets into per-source stacked bar segments, optionally filtered to one source.
    func stackedSegments(
        for granularity: StatsTimeGranularity,
        filteredSource: String? = nil,
        fallbackSourceName: String = "GaitFit"
    ) -> [StepStackedSegment] {
        let sourceOrder = orderedSources(for: granularity)
        let orderIndex = Dictionary(uniqueKeysWithValues: sourceOrder.enumerated().map { ($1, $0) })

        var segments: [StepStackedSegment] = []
        for bucket in buckets(for: granularity) {
            let slices: [StepSourceSlice]
            if !bucket.sourceBreakdown.isEmpty {
                slices = bucket.sourceBreakdown
                    .filter { slice in
                        slice.steps > 0 && (filteredSource == nil || slice.sourceName == filteredSource)
                    }
                    .sorted {
                        (orderIndex[$0.sourceName] ?? Int.max) < (orderIndex[$1.sourceName] ?? Int.max)
                    }
            } else if bucket.steps > 0 && (filteredSource == nil || filteredSource == fallbackSourceName) {
                slices = [StepSourceSlice(sourceName: fallbackSourceName, steps: bucket.steps)]
            } else {
                slices = []
            }

            for slice in slices {
                segments.append(
                    StepStackedSegment(
                        date: bucket.date,
                        sourceName: slice.sourceName,
                        steps: slice.steps
                    )
                )
            }
        }
        return segments
    }

    var peakHourBucket: StepTimeBucket? {
        hourlyBuckets
            .filter { $0.steps > 0 }
            .max { $0.steps < $1.steps }
    }

    var activeHoursCount: Int {
        hourlyBuckets.filter { $0.steps > 0 }.count
    }

    var weeklyAverageSteps: Int {
        guard !weeklyBuckets.isEmpty else { return 0 }
        let total = weeklyBuckets.reduce(0.0) { $0 + $1.steps }
        return Int((total / Double(weeklyBuckets.count)).rounded())
    }

    func weeklyAverageSteps(forSource sourceName: String?) -> Int {
        guard !weeklyBuckets.isEmpty else { return 0 }
        let total = weeklyBuckets.reduce(0.0) { $0 + $1.steps(forSource: sourceName) }
        return Int((total / Double(weeklyBuckets.count)).rounded())
    }

    var todayEstimatedDistanceKm: Double {
        max(0, todayStats.totalSteps) * 0.00076
    }

    var todayEstimatedCalories: Int {
        Int((max(0, todayStats.totalSteps) * 0.04).rounded())
    }

    /// Computes today's cumulative step curve from 00:00 up through the current hour.
    func cumulativeTodayPoints(now: Date = Date(), calendar: Calendar = .current) -> [StepTimeBucket] {
        guard !hourlyBuckets.isEmpty else { return [] }
        let currentHour = calendar.component(.hour, from: now)
        let prefixCount = min(hourlyBuckets.count, max(1, currentHour + 1))

        var runningTotal: Double = 0
        var points: [StepTimeBucket] = []
        points.reserveCapacity(prefixCount)

        for bucket in hourlyBuckets.prefix(prefixCount) {
            runningTotal += max(0, bucket.steps)
            points.append(StepTimeBucket(date: bucket.date, steps: runningTotal))
        }
        return points
    }
}

nonisolated struct TimestampedStepEntry: Equatable, Sendable {
    let date: Date
    let steps: Double
    let sourceName: String

    init(date: Date, steps: Double, sourceName: String = "GaitFit") {
        self.date = date
        self.steps = steps
        self.sourceName = sourceName
    }
}

nonisolated enum StepAnalyticsBuilder {
    static func hourlyWindow(now: Date = Date(), calendar: Calendar = .current) -> (
        start: Date, lastBucketStart: Date, end: Date
    ) {
        let startOfDay = calendar.startOfDay(for: now)
        let lastBucket = calendar.date(byAdding: .hour, value: 23, to: startOfDay) ?? startOfDay
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
        return (startOfDay, lastBucket, endOfDay)
    }

    static func recentFiveMinuteWindow(now: Date = Date(), calendar: Calendar = .current) -> (
        start: Date, lastBucketStart: Date, end: Date
    ) {
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: now)
        let flooredMinute = ((components.minute ?? 0) / 5) * 5
        var aligned = components
        aligned.minute = flooredMinute
        aligned.second = 0
        let lastBucket = calendar.date(from: aligned) ?? now
        let start = calendar.date(byAdding: .minute, value: -55, to: lastBucket) ?? lastBucket
        let end = calendar.date(byAdding: .minute, value: 5, to: lastBucket) ?? lastBucket
        return (start, lastBucket, end)
    }

    static func sevenDayWindow(now: Date = Date(), calendar: Calendar = .current) -> (
        start: Date, lastBucketStart: Date, end: Date
    ) {
        let startOfToday = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -6, to: startOfToday) ?? startOfToday
        let end = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? startOfToday
        return (start, startOfToday, end)
    }

    /// Aggregates timestamped, source-tagged step entries into hourly, 5-minute, and 7-day buckets.
    static func buildBuckets(
        from entries: [TimestampedStepEntry],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> (hourly: [StepTimeBucket], recentMinutes: [StepTimeBucket], weekly: [StepTimeBucket]) {
        // 1. Hourly (24 buckets for today)
        let hourWin = hourlyWindow(now: now, calendar: calendar)
        var hourBySource: [Date: [String: Double]] = [:]
        for entry in entries where entry.date >= hourWin.start && entry.date < hourWin.end {
            let comps = calendar.dateComponents([.year, .month, .day, .hour], from: entry.date)
            if let bucketDate = calendar.date(from: comps) {
                hourBySource[bucketDate, default: [:]][entry.sourceName, default: 0] += entry.steps
            }
        }
        let hourly: [StepTimeBucket] = (0..<24).compactMap { offset in
            guard let date = calendar.date(byAdding: .hour, value: offset, to: hourWin.start) else { return nil }
            return makeBucket(date: date, sourceMap: hourBySource[date] ?? [:])
        }

        // 2. Last 60 minutes (12 x 5-minute buckets)
        let minWin = recentFiveMinuteWindow(now: now, calendar: calendar)
        var minuteBySource: [Date: [String: Double]] = [:]
        for entry in entries where entry.date >= minWin.start && entry.date < minWin.end {
            let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: entry.date)
            var floored = comps
            floored.minute = ((comps.minute ?? 0) / 5) * 5
            floored.second = 0
            if let bucketDate = calendar.date(from: floored) {
                minuteBySource[bucketDate, default: [:]][entry.sourceName, default: 0] += entry.steps
            }
        }
        let recentMinutes: [StepTimeBucket] = (0..<12).compactMap { index in
            guard let date = calendar.date(byAdding: .minute, value: index * 5, to: minWin.start) else { return nil }
            return makeBucket(date: date, sourceMap: minuteBySource[date] ?? [:])
        }

        // 3. Past 7 days (7 daily buckets ending today)
        let weekWin = sevenDayWindow(now: now, calendar: calendar)
        var dayBySource: [Date: [String: Double]] = [:]
        for entry in entries where entry.date >= weekWin.start && entry.date < weekWin.end {
            let dayStart = calendar.startOfDay(for: entry.date)
            dayBySource[dayStart, default: [:]][entry.sourceName, default: 0] += entry.steps
        }
        let weekly: [StepTimeBucket] = (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: weekWin.start) else { return nil }
            return makeBucket(date: date, sourceMap: dayBySource[date] ?? [:])
        }

        return (hourly, recentMinutes, weekly)
    }

    private static func makeBucket(date: Date, sourceMap: [String: Double]) -> StepTimeBucket {
        let slices =
            sourceMap
            .filter { $0.value > 0 }
            .map { StepSourceSlice(sourceName: $0.key, steps: $0.value) }
            .sorted { lhs, rhs in
                if lhs.steps == rhs.steps {
                    return lhs.sourceName < rhs.sourceName
                }
                return lhs.steps > rhs.steps
            }
        let total = slices.reduce(0.0) { $0 + $1.steps }
        return StepTimeBucket(date: date, steps: total, sourceBreakdown: slices)
    }
}
