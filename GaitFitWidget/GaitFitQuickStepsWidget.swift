import AppIntents
import SwiftUI
import WidgetKit

struct QuickStepsWidgetConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Quick Steps"
    static let description = IntentDescription(
        "Add +100, +1,000, or +10,000 steps directly from your Home Screen without opening GaitFit."
    )
}

struct QuickStepsTimelineEntry: TimelineEntry {
    let date: Date
    let todaySteps: Int?
    let feedback: WidgetFeedbackState?
}

struct QuickStepsTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> QuickStepsTimelineEntry {
        QuickStepsTimelineEntry(date: Date(), todaySteps: 6_420, feedback: nil)
    }

    func snapshot(
        for configuration: QuickStepsWidgetConfigurationIntent,
        in context: Context
    ) async -> QuickStepsTimelineEntry {
        if context.isPreview {
            return QuickStepsTimelineEntry(date: Date(), todaySteps: 6_420, feedback: nil)
        }

        let now = Date()
        let total = await WidgetHealthKitHelper.fetchTodayTotalSteps(now: now)
        let feedback = WidgetFeedbackState.loadRecent(now: now)
        return QuickStepsTimelineEntry(
            date: now,
            todaySteps: total.map { Int($0.rounded()) },
            feedback: feedback
        )
    }

    func timeline(
        for configuration: QuickStepsWidgetConfigurationIntent,
        in context: Context
    ) async -> Timeline<QuickStepsTimelineEntry> {
        let now = Date()
        let total = await WidgetHealthKitHelper.fetchTodayTotalSteps(now: now)
        let feedback = WidgetFeedbackState.loadRecent(now: now)
        let entry = QuickStepsTimelineEntry(
            date: now,
            todaySteps: total.map { Int($0.rounded()) },
            feedback: feedback
        )

        // If a confirmation badge is showing, refresh right after it expires; otherwise refresh every 15m.
        let refreshInterval: TimeInterval = feedback != nil ? 14 : 900
        let nextRefresh = now.addingTimeInterval(refreshInterval)
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }
}

struct GaitFitQuickStepsWidget: Widget {
    let kind: String = QuickStepsWidgetSpec.kind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: QuickStepsWidgetConfigurationIntent.self,
            provider: QuickStepsTimelineProvider()
        ) { entry in
            QuickStepsWidgetView(entry: entry)
        }
        .configurationDisplayName("Quick Steps")
        .description("Add +100, +1,000, or +10,000 steps directly from your Home Screen without opening GaitFit.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct QuickStepsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: QuickStepsTimelineEntry

    private var accent: Color {
        Color(red: 0.08, green: 0.48, blue: 0.96)
    }

    private var accentSecondary: Color {
        Color(red: 0.25, green: 0.68, blue: 1.0)
    }

    private var surfaceFill: Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.045)
    }

    private var borderStroke: Color {
        colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.07)
    }

    private var primaryInk: Color {
        colorScheme == .dark ? Color(white: 0.96) : Color(white: 0.08)
    }

    private var mutedInk: Color {
        colorScheme == .dark ? Color(white: 0.62) : Color(white: 0.45)
    }

    private var containerBackgroundColor: Color {
        colorScheme == .dark ? Color(red: 0.07, green: 0.08, blue: 0.11) : Color.white
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallLayout
            default:
                mediumLayout
            }
        }
        .containerBackground(for: .widget) {
            containerBackgroundColor
        }
    }

    private var mediumLayout: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [accent, accentSecondary],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 34, height: 34)
                        Image(systemName: "figure.walk")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Color.white)
                    }
                    .widgetAccentable()

                    VStack(alignment: .leading, spacing: 1) {
                        Text("TODAY")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(mutedInk)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(formattedSteps)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .contentTransition(.numericText())
                                .foregroundStyle(primaryInk)
                                .privacySensitive()
                            Text("steps")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(mutedInk)
                        }
                    }
                }

                Spacer(minLength: 4)

                if let feedback = entry.feedback {
                    feedbackBadge(feedback)
                } else if let autoWalkURL = QuickStepsWidgetSpec.autoWalkDeepLink {
                    Link(destination: autoWalkURL) {
                        HStack(spacing: 4) {
                            Image(systemName: "figure.walk")
                                .font(.system(size: 11, weight: .bold))
                            Text("Auto Walk")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(accent.opacity(colorScheme == .dark ? 0.18 : 0.10)))
                    }
                    .widgetAccentable()
                }
            }

            HStack(spacing: 8) {
                ForEach(QuickStepsWidgetSpec.allowedPresetAmounts, id: \.self) { amount in
                    Button(intent: QuickAddPresetStepsIntent(amount: amount)) {
                        VStack(spacing: 2) {
                            Text("+\(amount.formatted(.number))")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(amount == 10_000 ? Color.white : primaryInk)
                            Text("steps")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(amount == 10_000 ? Color.white.opacity(0.82) : mutedInk)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(
                                    amount == 10_000
                                        ? AnyShapeStyle(
                                            LinearGradient(
                                                colors: [accent, accentSecondary],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        : AnyShapeStyle(surfaceFill)
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(amount == 10_000 ? Color.clear : borderStroke, lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)
                    .widgetAccentable(amount == 10_000)
                }
            }
            .frame(maxHeight: 56)
        }
        .padding(.vertical, 2)
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("GAITFIT")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(mutedInk)
                    Text(formattedSteps)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(primaryInk)
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)
                        .privacySensitive()
                }
                Spacer(minLength: 2)
                if let feedback = entry.feedback {
                    Image(systemName: feedback.isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(feedback.isError ? Color.orange : Color.green)
                } else {
                    Image(systemName: "figure.walk")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(accent)
                        .widgetAccentable()
                }
            }

            VStack(spacing: 5) {
                ForEach(QuickStepsWidgetSpec.allowedPresetAmounts, id: \.self) { amount in
                    Button(intent: QuickAddPresetStepsIntent(amount: amount)) {
                        HStack {
                            Image(systemName: amount == 10_000 ? "bolt.fill" : "plus")
                                .font(.system(size: 9.5, weight: .bold))
                            Spacer()
                            Text("+\(amount.formatted(.number))")
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .monospacedDigit()
                        }
                        .foregroundStyle(amount == 10_000 ? Color.white : primaryInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(
                                    amount == 10_000
                                        ? AnyShapeStyle(accent)
                                        : AnyShapeStyle(surfaceFill)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .widgetAccentable(amount == 10_000)
                }
            }
        }
    }

    private var formattedSteps: String {
        if let todaySteps = entry.todaySteps {
            return todaySteps.formatted(.number)
        }
        return "—"
    }

    private func feedbackBadge(_ feedback: WidgetFeedbackState) -> some View {
        HStack(spacing: 4) {
            Image(systemName: feedback.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 10.5, weight: .bold))
            Text(feedback.message)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .lineLimit(1)
        }
        .foregroundStyle(feedback.isError ? Color.orange : Color.green)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            Capsule().fill(
                (feedback.isError ? Color.orange : Color.green)
                    .opacity(colorScheme == .dark ? 0.2 : 0.12)
            )
        )
    }
}
