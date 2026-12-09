import ActivityKit
import WidgetKit
import SwiftUI

private enum WidgetTheme {
    static let lightAccent = Color(red: 0.055, green: 0.580, blue: 0.490)
    static let lightAccentSecondary = Color(red: 0.051, green: 0.498, blue: 0.620)
    static let darkAccent = Color(red: 0.133, green: 0.827, blue: 0.698)
    static let darkAccentSecondary = Color(red: 0.220, green: 0.741, blue: 0.973)
    static let lightWarning = Color(red: 0.851, green: 0.510, blue: 0.094)
    static let darkWarning = Color(red: 0.984, green: 0.749, blue: 0.141)
}

private struct LiveActivityCountdownText: View {
    let state: WalkAttributes.ContentState

    var body: some View {
        if !state.isPaused, let endDate = state.endDate, endDate > .now {
            Text(timerInterval: Date.now...endDate, countsDown: true)
        } else {
            Text(state.timeRemaining)
        }
    }
}

private struct LockScreenWalkBanner: View {
    @Environment(\.colorScheme) private var colorScheme
    let context: ActivityViewContext<WalkAttributes>

    private var isDark: Bool { colorScheme == .dark }
    private var isPaused: Bool { context.state.isPaused || context.state.timeRemaining == "Paused" }

    private var accent: Color { isDark ? WidgetTheme.darkAccent : WidgetTheme.lightAccent }
    private var accentSecondary: Color { isDark ? WidgetTheme.darkAccentSecondary : WidgetTheme.lightAccentSecondary }
    private var warning: Color { isDark ? WidgetTheme.darkWarning : WidgetTheme.lightWarning }
    private var statusColor: Color { isPaused ? warning : accent }

    private var primaryInk: Color { isDark ? .white : Color(red: 0.07, green: 0.085, blue: 0.11) }
    private var secondaryInk: Color { isDark ? Color.white.opacity(0.55) : Color.black.opacity(0.48) }
    private var trackColor: Color { isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.07) }

    private var progress: Double {
        let total = max(1.0, Double(context.attributes.targetTotal))
        return min(1.0, max(0.0, Double(context.state.stepsInjected) / total))
    }

    private var progressGradient: LinearGradient {
        if isPaused {
            return LinearGradient(colors: [warning.opacity(0.8), warning], startPoint: .leading, endPoint: .trailing)
        }
        return LinearGradient(colors: [accent, accentSecondary], startPoint: .leading, endPoint: .trailing)
    }

    var body: some View {
        ZStack {
            // Subtle atmospheric corner glow
            RadialGradient(
                colors: [
                    statusColor.opacity(isDark ? 0.22 : 0.12),
                    Color.clear
                ],
                center: .topTrailing,
                startRadius: 4,
                endRadius: 190
            )

            VStack(spacing: 14) {
                // Header Row: Brand + Live Status Pill
                HStack(alignment: .center) {
                    HStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(statusColor.opacity(0.16))
                                .frame(width: 24, height: 24)
                            Image(systemName: "figure.walk")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(statusColor)
                        }
                        Text("GaitFit")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(primaryInk)
                    }

                    Spacer()

                    HStack(spacing: 5) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 6, height: 6)
                        Text(isPaused ? "PAUSED" : "WALKING")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(statusColor)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(statusColor.opacity(0.14)))
                }

                // Telemetry Row: Countdown + Steps + Circular Mini Gauge
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("REMAINING")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(secondaryInk)
                        LiveActivityCountdownText(state: context.state)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(primaryInk)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("INJECTED")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(secondaryInk)
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text("+\(context.state.stepsInjected.formatted(.number))")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(accent)
                            Text("/ \(context.attributes.targetTotal.formatted(.number))")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(secondaryInk)
                        }
                    }

                    // Mini Circular Progress Ring
                    ZStack {
                        Circle()
                            .stroke(trackColor, lineWidth: 4.5)
                            .frame(width: 42, height: 42)
                        Circle()
                            .trim(from: 0, to: CGFloat(progress))
                            .stroke(progressGradient, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                            .frame(width: 42, height: 42)
                            .rotationEffect(.degrees(-90))
                        Text("\(Int((progress * 100).rounded()))%")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(primaryInk)
                    }
                }

                // Sleek Gradient Capsule Progress Bar
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(trackColor)
                        .frame(height: 6)
                    Capsule()
                        .fill(progressGradient)
                        .frame(height: 6)
                        .scaleEffect(x: max(0.02, CGFloat(progress)), y: 1.0, anchor: .leading)
                }
            }
            .padding(16)
        }
        .background(isDark ? Color(red: 0.067, green: 0.082, blue: 0.106) : Color.white)
    }
}

struct StepsWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkAttributes.self) { context in
            LockScreenWalkBanner(context: context)
                .activityBackgroundTint(Color(UIColor.systemBackground).opacity(0.95))
                .activitySystemActionForegroundColor(Color.primary)

        } dynamicIsland: { context in
            let isPaused = context.state.isPaused || context.state.timeRemaining == "Paused"
            let accent = WidgetTheme.darkAccent
            let accentSecondary = WidgetTheme.darkAccentSecondary
            let statusColor = isPaused ? WidgetTheme.darkWarning : accent
            let total = max(1.0, Double(context.attributes.targetTotal))
            let progress = min(1.0, max(0.0, Double(context.state.stepsInjected) / total))
            let progressGradient = LinearGradient(
                colors: isPaused ? [WidgetTheme.darkWarning.opacity(0.8), WidgetTheme.darkWarning] : [accent, accentSecondary],
                startPoint: .leading,
                endPoint: .trailing
            )

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(statusColor)
                                .frame(width: 6, height: 6)
                            Text(isPaused ? "PAUSED" : "WALKING")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(statusColor)
                        }
                        LiveActivityCountdownText(state: context.state)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("STEPS")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.8)
                            .foregroundStyle(.white.opacity(0.55))
                        Text("+\(context.state.stepsInjected.formatted(.number))")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.14))
                                .frame(height: 6)
                            Capsule()
                                .fill(progressGradient)
                                .frame(height: 6)
                                .scaleEffect(x: max(0.02, CGFloat(progress)), y: 1.0, anchor: .leading)
                        }

                        HStack {
                            Text("GaitFit Auto Walk")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.55))
                            Spacer()
                            Text("\(Int((progress * 100).rounded()))% · \(context.attributes.targetTotal.formatted(.number)) target")
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.75))
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 4)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: "figure.walk")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(statusColor)
                }
                .padding(.leading, 2)
            } compactTrailing: {
                Text("+\(context.state.stepsInjected.formatted(.number))")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(accent)
                    .padding(.trailing, 2)
            } minimal: {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.18), lineWidth: 2)
                    Circle()
                        .trim(from: 0, to: CGFloat(progress))
                        .stroke(statusColor, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: "figure.walk")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(statusColor)
                }
                .padding(2)
            }
        }
    }
}
