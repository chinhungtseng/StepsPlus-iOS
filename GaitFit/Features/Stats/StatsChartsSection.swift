import Charts
import SwiftUI
import UIKit

nonisolated enum StatsSourcePalette {
    static let iPhoneColor = Color(
        UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.486, green: 0.549, blue: 1.000, alpha: 1)
                : UIColor(red: 0.357, green: 0.427, blue: 0.941, alpha: 1)
        }
    )

    static let roseColor = Color(
        UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.984, green: 0.443, blue: 0.522, alpha: 1)
                : UIColor(red: 0.882, green: 0.357, blue: 0.471, alpha: 1)
        }
    )

    static let violetColor = Color(
        UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.655, green: 0.545, blue: 0.980, alpha: 1)
                : UIColor(red: 0.545, green: 0.361, blue: 0.965, alpha: 1)
        }
    )

    static func isAppSource(_ sourceName: String, appName: String = "GaitFit") -> Bool {
        sourceName == appName || sourceName == "GaitFit" || sourceName == "Steps+" || sourceName == "Step+"
    }

    static func color(for sourceName: String, appName: String = "GaitFit") -> Color {
        if isAppSource(sourceName, appName: appName) {
            return AppTheme.accent
        }
        let lower = sourceName.lowercased()
        if lower.contains("watch") {
            return AppTheme.accentSecondary
        }
        if lower.contains("iphone") {
            return iPhoneColor
        }
        let fallbacks: [Color] = [AppTheme.warning, roseColor, violetColor]
        let hash = sourceName.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
        return fallbacks[abs(hash) % fallbacks.count]
    }
}

struct StatsActivityBarChartCard: View {
    @Environment(\.appLanguage) private var lang

    let snapshot: StepAnalyticsSnapshot
    let enableDailyLimit: Bool
    let dailyStepLimit: Int

    @State private var granularity: StatsTimeGranularity = .hourly
    @State private var selectedDate: Date?
    @State private var selectedSourceFilter: String?
    @Namespace private var granularityNamespace

    private var activeBuckets: [StepTimeBucket] {
        snapshot.buckets(for: granularity)
    }

    private var orderedSources: [String] {
        let detected = snapshot.orderedSources(for: granularity)
        if !detected.isEmpty {
            return detected
        }
        return activeBuckets.contains { $0.steps > 0 } ? [Bundle.main.appName] : []
    }

    private var effectiveSourceFilter: String? {
        guard let selectedSourceFilter, orderedSources.contains(selectedSourceFilter) else {
            return nil
        }
        return selectedSourceFilter
    }

    private var stackedSegments: [StepStackedSegment] {
        snapshot.stackedSegments(
            for: granularity,
            filteredSource: effectiveSourceFilter,
            fallbackSourceName: Bundle.main.appName
        )
    }

    private var maxBucketSteps: Double {
        activeBuckets.map { bucketDisplayTotal($0) }.max() ?? 0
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
        activeBuckets
            .filter { bucketDisplayTotal($0) > 0 }
            .max { bucketDisplayTotal($0) < bucketDisplayTotal($1) }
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
        case .hourly: return 3
        case .lastHourMinutes: return 4.5
        case .sevenDays: return 6
        }
    }

    private var calloutText: String {
        if let selected = selectedBucket {
            let rangeText = bucketRangeLabel(for: selected.date)
            let stepsValue = Int(bucketDisplayTotal(selected).rounded())
            let stepsText = L10n.stepsCount(stepsValue, language: lang)
            return "\(rangeText) · \(stepsText)"
        }
        switch granularity {
        case .hourly, .lastHourMinutes:
            if let peak = peakBucket {
                let prefix = effectiveSourceFilter.map { "\($0) · " } ?? ""
                return prefix
                    + L10n.peakCallout(
                        timeLabel: bucketShortLabel(for: peak.date),
                        steps: Int(bucketDisplayTotal(peak).rounded()),
                        language: lang
                    )
            }
            return lang.str(.noActivityInRange)
        case .sevenDays:
            if hasAnyActivity {
                let avg = snapshot.weeklyAverageSteps(forSource: effectiveSourceFilter)
                let prefix = effectiveSourceFilter.map { "\($0) · " } ?? ""
                return prefix + L10n.weeklyAverageCallout(avg, language: lang)
            }
            return lang.str(.noActivityInRange)
        }
    }

    private var selectedBucketSlices: [StepSourceSlice] {
        guard let selected = selectedBucket else { return [] }
        return selected.sourceBreakdown.filter { slice in
            slice.steps > 0 && (effectiveSourceFilter == nil || slice.sourceName == effectiveSourceFilter)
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

                // Active / Peak Summary Callout Banner (+ per-source scrub breakdown)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(
                                effectiveSourceFilter.map {
                                    StatsSourcePalette.color(for: $0, appName: Bundle.main.appName)
                                } ?? (hasAnyActivity ? AppTheme.accent : AppTheme.mutedInk.opacity(0.4))
                            )
                            .frame(width: 6, height: 6)
                        Text(calloutText)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(selectedBucket != nil ? AppTheme.accent : AppTheme.ink)
                            .lineLimit(1)
                            .accessibilityIdentifier("stats.activityChart.callout")
                        Spacer()
                    }

                    if selectedBucketSlices.count > 1 {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(selectedBucketSlices) { slice in
                                    HStack(spacing: 4) {
                                        Circle()
                                            .fill(
                                                StatsSourcePalette.color(
                                                    for: slice.sourceName,
                                                    appName: Bundle.main.appName
                                                )
                                            )
                                            .frame(width: 6, height: 6)
                                        Text("\(slice.sourceName) \(Int(slice.steps.rounded()).formatted(.number))")
                                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(selectedBucket != nil ? AppTheme.accent.opacity(0.10) : AppTheme.subtleFill)
                )

                // Interactive Stacked Bar Chart Categorized by Data Source
                ZStack {
                    Chart {
                        ForEach(stackedSegments) { segment in
                            let isDimmed = selectedBucket != nil && selectedBucket?.id != segment.date
                            BarMark(
                                x: .value("Time", segment.date),
                                y: .value("Steps", segment.steps),
                                width: barWidth
                            )
                            .cornerRadius(barCornerRadius)
                            .foregroundStyle(by: .value("Source", segment.sourceName))
                            .opacity(isDimmed ? 0.30 : 1.0)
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
                    .chartForegroundStyleScale(
                        domain: orderedSources,
                        range: orderedSources.map {
                            StatsSourcePalette.color(for: $0, appName: Bundle.main.appName)
                        }
                    )
                    .chartLegend(.hidden)
                    .chartXSelection(value: $selectedDate)
                    .chartXScale(domain: xAxisDomain)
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

                // Color-Coded Source Legend & Filter Pills
                if !orderedSources.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            if orderedSources.count > 1 {
                                sourceFilterChip(
                                    title: lang.str(.allSources),
                                    color: AppTheme.ink,
                                    isSelected: effectiveSourceFilter == nil,
                                    identifier: "stats.chart.source.all"
                                ) {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        selectedSourceFilter = nil
                                    }
                                }
                            }

                            ForEach(orderedSources, id: \.self) { sourceName in
                                let tint = StatsSourcePalette.color(for: sourceName, appName: Bundle.main.appName)
                                let isSelected = effectiveSourceFilter == sourceName
                                sourceFilterChip(
                                    title: sourceName,
                                    color: tint,
                                    isSelected: isSelected || orderedSources.count == 1,
                                    identifier: "stats.chart.source.\(sourceName.lowercased())"
                                ) {
                                    guard orderedSources.count > 1 else { return }
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        selectedSourceFilter = isSelected ? nil : sourceName
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 1)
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

    private func sourceFilterChip(
        title: String,
        color: Color,
        isSelected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Circle()
                    .fill(color)
                    .frame(width: 7, height: 7)
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(isSelected ? AppTheme.ink : AppTheme.mutedInk)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isSelected ? color.opacity(0.14) : AppTheme.subtleFill)
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? color.opacity(0.45) : AppTheme.border, lineWidth: 0.9)
            )
        }
        .buttonStyle(ScalePressButtonStyle())
        .accessibilityIdentifier(identifier)
    }

    private func bucketDisplayTotal(_ bucket: StepTimeBucket) -> Double {
        if let filter = effectiveSourceFilter {
            return bucket.steps(forSource: filter)
        }
        let breakdownSum = bucket.sourceBreakdown.reduce(0.0) { $0 + $1.steps }
        return breakdownSum > 0 ? breakdownSum : bucket.steps
    }

    private var xAxisDomain: ClosedRange<Date> {
        guard let first = activeBuckets.first?.date, let last = activeBuckets.last?.date, first <= last else {
            let now = Date()
            return now...now.addingTimeInterval(3600)
        }
        let pad: TimeInterval
        switch granularity {
        case .hourly: pad = 1800
        case .lastHourMinutes: pad = 150
        case .sevenDays: pad = 43_200
        }
        return first.addingTimeInterval(-pad)...last.addingTimeInterval(pad)
    }

    private var chartYAxisMax: Double {
        let baseMax = max(100, maxBucketSteps * 1.15)
        if granularity == .sevenDays && enableDailyLimit && dailyStepLimit > 0 {
            return max(baseMax, Double(dailyStepLimit) * 1.12)
        }
        return baseMax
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
