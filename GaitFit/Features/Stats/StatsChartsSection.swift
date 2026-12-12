import Charts
import SwiftUI

struct StatsActivityBarChartCard: View {
    @Environment(\.appLanguage) private var lang

    let snapshot: StepAnalyticsSnapshot
    let enableDailyLimit: Bool
    let dailyStepLimit: Int

    @State private var granularity: StatsTimeGranularity = .hourly
    @State private var selectedDate: Date?
    @Namespace private var granularityNamespace

    private var activeBuckets: [StepTimeBucket] {
        snapshot.buckets(for: granularity)
    }

    private var maxBucketSteps: Double {
        activeBuckets.map(\.steps).max() ?? 0
    }

    private var hasAnyActivity: Bool {
        maxBucketSteps > 0
    }

    private var selectedBucket: StepTimeBucket? {
        guard let selectedDate, !activeBuckets.isEmpty else { return nil }
        return activeBuckets.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    private var peakBucket: StepTimeBucket? {
        activeBuckets.filter { $0.steps > 0 }.max { $0.steps < $1.steps }
    }

    private var barWidth: MarkDimension {
        switch granularity {
        case .hourly: return .fixed(8)
        case .lastHourMinutes: return .fixed(16)
        case .sevenDays: return .fixed(24)
        }
    }

    private var barCornerRadius: CGFloat {
        switch granularity {
        case .hourly: return 3.5
        case .lastHourMinutes: return 5
        case .sevenDays: return 7
        }
    }

    private var calloutText: String {
        if let selected = selectedBucket {
            let rangeText = bucketRangeLabel(for: selected.date)
            let stepsText = L10n.stepsCount(Int(selected.steps.rounded()), language: lang)
            return "\(rangeText) · \(stepsText)"
        }
        switch granularity {
        case .hourly, .lastHourMinutes:
            if let peak = peakBucket {
                return L10n.peakCallout(
                    timeLabel: bucketShortLabel(for: peak.date),
                    steps: Int(peak.steps.rounded()),
                    language: lang
                )
            }
            return lang.str(.noActivityInRange)
        case .sevenDays:
            if hasAnyActivity {
                return L10n.weeklyAverageCallout(snapshot.weeklyAverageSteps, language: lang)
            }
            return lang.str(.noActivityInRange)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderLabel(title: lang.str(.activityTimeline))

            VStack(alignment: .leading, spacing: 14) {
                // 3-way Granularity Switcher (Hours / 60 Min / 7 Days)
                HStack(spacing: 4) {
                    granularityButton(.hourly, title: lang.str(.chartHourly), id: "stats.chart.range.hourly")
                    granularityButton(
                        .lastHourMinutes,
                        title: lang.str(.chartLastHour),
                        id: "stats.chart.range.minutes"
                    )
                    granularityButton(.sevenDays, title: lang.str(.chartSevenDays), id: "stats.chart.range.weekly")
                }
                .padding(3.5)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(AppTheme.subtleFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                )

                // Active / Peak Summary Callout Pill
                HStack(spacing: 6) {
                    Circle()
                        .fill(hasAnyActivity ? AppTheme.accent : AppTheme.mutedInk.opacity(0.4))
                        .frame(width: 6, height: 6)
                    Text(calloutText)
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(selectedBucket != nil ? AppTheme.accent : AppTheme.ink)
                        .lineLimit(1)
                        .accessibilityIdentifier("stats.activityChart.callout")
                    Spacer()
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(selectedBucket != nil ? AppTheme.accent.opacity(0.11) : AppTheme.subtleFill)
                )

                // Interactive Swift Charts Bar Chart
                ZStack {
                    Chart {
                        ForEach(activeBuckets) { bucket in
                            let isHighlighted = selectedBucket?.id == bucket.id
                            let isPeak = selectedBucket == nil && peakBucket?.id == bucket.id && bucket.steps > 0
                            BarMark(
                                x: .value("Time", bucket.date),
                                y: .value("Steps", bucket.steps),
                                width: barWidth
                            )
                            .cornerRadius(barCornerRadius)
                            .foregroundStyle(barFill(isHighlighted: isHighlighted, isPeak: isPeak))
                        }

                        if granularity == .sevenDays && enableDailyLimit && dailyStepLimit > 0 {
                            RuleMark(y: .value("Limit", Double(dailyStepLimit)))
                                .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                                .foregroundStyle(AppTheme.warning.opacity(0.8))
                                .annotation(position: .top, alignment: .trailing) {
                                    Text(lang.str(.dailyLimitLine))
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(AppTheme.warning)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1.5)
                                        .background(Capsule().fill(AppTheme.warning.opacity(0.14)))
                                }
                        }

                        if let selected = selectedBucket {
                            RuleMark(x: .value("Selected", selected.date))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                .foregroundStyle(AppTheme.accent.opacity(0.55))
                        }
                    }
                    .chartXSelection(value: $selectedDate)
                    .chartYScale(domain: 0...chartYAxisMax)
                    .chartXAxis {
                        xAxisContent
                    }
                    .chartYAxis {
                        AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                                .foregroundStyle(AppTheme.hairline)
                            AxisValueLabel {
                                if let num = value.as(Double.self) {
                                    Text(Int(num.rounded()).formatted(.number.notation(.compactName)))
                                        .font(.system(size: 10, weight: .medium, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(AppTheme.mutedInk)
                                }
                            }
                        }
                    }
                    .frame(height: 176)
                    .accessibilityIdentifier("stats.activityChart")

                    if !hasAnyActivity {
                        Text(lang.str(.noActivityInRange))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(AppTheme.mutedInk)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(AppTheme.surface.opacity(0.92)))
                            .overlay(Capsule().strokeBorder(AppTheme.border, lineWidth: 0.8))
                            .allowsHitTesting(false)
                    }
                }

                if hasAnyActivity {
                    HStack(spacing: 5) {
                        Image(systemName: "hand.tap")
                            .font(.system(size: 10.5))
                        Text(lang.str(.tapBarToInspect))
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(AppTheme.mutedInk.opacity(0.85))
                }
            }
            .fancyCard(cornerRadius: 22, padding: 16)
        }
    }

    private var chartYAxisMax: Double {
        let baseMax = max(100, maxBucketSteps * 1.15)
        if granularity == .sevenDays && enableDailyLimit && dailyStepLimit > 0 {
            return max(baseMax, Double(dailyStepLimit) * 1.12)
        }
        return baseMax
    }

    private func barFill(isHighlighted: Bool, isPeak: Bool) -> AnyShapeStyle {
        if isHighlighted || isPeak {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [AppTheme.accent, AppTheme.accentSecondary],
                    startPoint: .bottom,
                    endPoint: .top
                )
            )
        }
        if selectedBucket != nil {
            return AnyShapeStyle(AppTheme.accent.opacity(0.24))
        }
        return AnyShapeStyle(AppTheme.accent.opacity(0.50))
    }

    @AxisContentBuilder
    private var xAxisContent: some AxisContent {
        switch granularity {
        case .hourly:
            AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(AppTheme.hairline.opacity(0.6))
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(
                            date.formatted(
                                Date.FormatStyle().hour(.twoDigits(amPM: .omitted)).locale(lang.locale)
                            )
                        )
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.mutedInk)
                    }
                }
            }
        case .lastHourMinutes:
            AxisMarks(values: .stride(by: .minute, count: 15)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(AppTheme.hairline.opacity(0.6))
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(
                            date.formatted(
                                Date.FormatStyle()
                                    .hour(.twoDigits(amPM: .omitted))
                                    .minute(.twoDigits)
                                    .locale(lang.locale)
                            )
                        )
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.mutedInk)
                    }
                }
            }
        case .sevenDays:
            AxisMarks(values: .stride(by: .day, count: 1)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(
                            date.formatted(
                                Date.FormatStyle().weekday(.abbreviated).locale(lang.locale)
                            )
                        )
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.mutedInk)
                    }
                }
            }
        }
    }

    private func granularityButton(_ target: StatsTimeGranularity, title: String, id: String) -> some View {
        let isSelected = granularity == target
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                granularity = target
                selectedDate = nil
            }
        } label: {
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(isSelected ? AppTheme.ink : AppTheme.mutedInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7.5)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 9.5, style: .continuous)
                            .fill(AppTheme.surface)
                            .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 2)
                            .overlay(
                                RoundedRectangle(cornerRadius: 9.5, style: .continuous)
                                    .strokeBorder(AppTheme.borderLeading, lineWidth: 0.7)
                            )
                            .matchedGeometryEffect(id: "StatsRangeThumb", in: granularityNamespace)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func bucketShortLabel(for date: Date) -> String {
        switch granularity {
        case .hourly, .lastHourMinutes:
            return date.formatted(
                Date.FormatStyle()
                    .hour(.twoDigits(amPM: .omitted))
                    .minute(.twoDigits)
                    .locale(lang.locale)
            )
        case .sevenDays:
            return date.formatted(
                Date.FormatStyle().weekday(.abbreviated).locale(lang.locale)
            )
        }
    }

    private func bucketRangeLabel(for date: Date) -> String {
        let calendar = Calendar.current
        switch granularity {
        case .hourly:
            let end = calendar.date(byAdding: .hour, value: 1, to: date) ?? date
            return "\(bucketShortLabel(for: date))–\(bucketShortLabel(for: end))"
        case .lastHourMinutes:
            let end = calendar.date(byAdding: .minute, value: 5, to: date) ?? date
            return "\(bucketShortLabel(for: date))–\(bucketShortLabel(for: end))"
        case .sevenDays:
            return date.formatted(
                Date.FormatStyle(date: .abbreviated, time: .omitted).locale(lang.locale)
            )
        }
    }
}

struct StatsCumulativeCurveCard: View {
    @Environment(\.appLanguage) private var lang

    let snapshot: StepAnalyticsSnapshot
    let enableDailyLimit: Bool
    let dailyStepLimit: Int

    private var cumulativePoints: [StepTimeBucket] {
        snapshot.cumulativeTodayPoints()
    }

    private var maxCumulative: Double {
        cumulativePoints.last?.steps ?? 0
    }

    private var yAxisMax: Double {
        let base = max(100, maxCumulative * 1.15)
        if enableDailyLimit && dailyStepLimit > 0 && maxCumulative > 0 {
            return max(base, Double(dailyStepLimit) * 1.08)
        }
        return base
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderLabel(title: lang.str(.cumulativePace))

            VStack(alignment: .leading, spacing: 10) {
                Chart {
                    ForEach(cumulativePoints) { point in
                        AreaMark(
                            x: .value("Hour", point.date),
                            y: .value("Cumulative", point.steps)
                        )
                        .interpolationMethod(.monotone)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    AppTheme.accent.opacity(0.28),
                                    AppTheme.accentSecondary.opacity(0.04),
                                    Color.clear,
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        LineMark(
                            x: .value("Hour", point.date),
                            y: .value("Cumulative", point.steps)
                        )
                        .interpolationMethod(.monotone)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .foregroundStyle(AppTheme.accentGradient)
                    }

                    if enableDailyLimit && dailyStepLimit > 0 {
                        RuleMark(y: .value("Limit", Double(dailyStepLimit)))
                            .lineStyle(StrokeStyle(lineWidth: 1.1, dash: [4, 4]))
                            .foregroundStyle(AppTheme.warning.opacity(0.8))
                            .annotation(position: .top, alignment: .trailing) {
                                Text(lang.str(.dailyLimitLine))
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(AppTheme.warning)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(Capsule().fill(AppTheme.warning.opacity(0.14)))
                            }
                    }
                }
                .chartYScale(domain: 0...yAxisMax)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(
                                    date.formatted(
                                        Date.FormatStyle().hour(.twoDigits(amPM: .omitted)).locale(lang.locale)
                                    )
                                )
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.mutedInk)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                            .foregroundStyle(AppTheme.hairline)
                        AxisValueLabel {
                            if let num = value.as(Double.self) {
                                Text(Int(num.rounded()).formatted(.number.notation(.compactName)))
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.mutedInk)
                            }
                        }
                    }
                }
                .frame(height: 132)
                .accessibilityIdentifier("stats.cumulativeChart")
            }
            .fancyCard(cornerRadius: 22, padding: 16)
        }
    }
}
