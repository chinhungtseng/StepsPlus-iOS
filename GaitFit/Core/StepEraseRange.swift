import Foundation

nonisolated enum StepEraseMode: String, CaseIterable, Identifiable, Sendable {
    case singleDay
    case dateRange

    var id: String { rawValue }
}

nonisolated enum StepErasePreset: String, CaseIterable, Identifiable, Sendable {
    case today
    case yesterday
    case last7Days
    case last30Days

    var id: String { rawValue }
}

/// Half-open `[start, end)` date range for previewing and erasing GaitFit-created HealthKit step samples.
nonisolated struct StepEraseRange: Equatable, Hashable, Sendable {
    let start: Date
    let end: Date

    var isValid: Bool {
        end > start
    }

    func contains(_ date: Date) -> Bool {
        date >= start && date < end
    }

    func overlapsToday(now: Date = Date(), calendar: Calendar = .current) -> Bool {
        let todayStart = calendar.startOfDay(for: now)
        let tomorrowStart =
            calendar.date(byAdding: .day, value: 1, to: todayStart) ?? todayStart.addingTimeInterval(86_400)
        return start < tomorrowStart && end > todayStart
    }

    static func forDay(_ day: Date, calendar: Calendar = .current) -> StepEraseRange {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return StepEraseRange(start: start, end: end)
    }

    /// Inclusive calendar day range from `startDay` through `endDay` (automatically orders swapped inputs).
    static func forDays(from startDay: Date, to endDay: Date, calendar: Calendar = .current) -> StepEraseRange {
        let first = calendar.startOfDay(for: min(startDay, endDay))
        let lastDayStart = calendar.startOfDay(for: max(startDay, endDay))
        let end = calendar.date(byAdding: .day, value: 1, to: lastDayStart) ?? lastDayStart.addingTimeInterval(86_400)
        return StepEraseRange(start: first, end: end)
    }

    /// Exact date/time window. Returns `nil` when `end <= start`.
    static func forExactInterval(from start: Date, to end: Date) -> StepEraseRange? {
        guard end > start else { return nil }
        return StepEraseRange(start: start, end: end)
    }

    static func forPreset(
        _ preset: StepErasePreset,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> StepEraseRange {
        let todayStart = calendar.startOfDay(for: now)
        switch preset {
        case .today:
            return forDay(todayStart, calendar: calendar)
        case .yesterday:
            let yesterday =
                calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart.addingTimeInterval(-86_400)
            return forDay(yesterday, calendar: calendar)
        case .last7Days:
            let start =
                calendar.date(byAdding: .day, value: -6, to: todayStart) ?? todayStart.addingTimeInterval(-6 * 86_400)
            return forDays(from: start, to: todayStart, calendar: calendar)
        case .last30Days:
            let start =
                calendar.date(byAdding: .day, value: -29, to: todayStart) ?? todayStart.addingTimeInterval(-29 * 86_400)
            return forDays(from: start, to: todayStart, calendar: calendar)
        }
    }
}
