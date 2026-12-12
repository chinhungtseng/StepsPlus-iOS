import SwiftUI

/// Isolated 1 Hz chronograph dial so countdown updates redraw only this card.
struct ChronographDialView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.appLanguage) private var lang
    var manager: AutoWalkManager
    @State private var pulseActive = false

    private var statusColor: Color {
        if !manager.isRunning { return AppTheme.mutedInk }
        return manager.isPaused ? AppTheme.warning : AppTheme.accent
    }

    private var statusText: String {
        if !manager.isRunning { return lang.t("Ready", zhHant: "就緒") }
        return manager.isPaused ? lang.t("Paused", zhHant: "已暫停") : lang.t("Walking", zhHant: "步行中")
    }

    private var ringGradient: AngularGradient {
        if manager.isPaused {
            return AngularGradient(
                colors: [AppTheme.warning.opacity(0.7), AppTheme.warning],
                center: .center,
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )
        }
        return AngularGradient(
            colors: [AppTheme.accent, AppTheme.accentSecondary, AppTheme.accent],
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360)
        )
    }

    private var estimatedFinishText: String? {
        guard manager.isRunning, !manager.isPaused, manager.timeRemaining > 0 else { return nil }
        let finish = Date.now.addingTimeInterval(manager.timeRemaining)
        let formattedTime = finish.formatted(
            Date.FormatStyle(date: .omitted, time: .shortened).locale(lang.locale)
        )
        return lang.t("Ends \(formattedTime)", zhHant: "預計 \(formattedTime) 結束")
    }

    var body: some View {
        let dialSize: CGFloat = 188
        let radius = dialSize / 2

        VStack(spacing: 10) {
            ZStack {
                if manager.isRunning {
                    Circle()
                        .fill(statusColor.opacity(colorScheme == .dark ? 0.16 : 0.10))
                        .frame(width: dialSize + 18, height: dialSize + 18)
                        .blur(radius: 18)
                        .scaleEffect(pulseActive && !manager.isPaused ? 1.04 : 0.96)
                        .animation(
                            manager.isPaused
                                ? .easeOut(duration: 0.3)
                                : .easeInOut(duration: 1.8).repeatForever(autoreverses: true),
                            value: pulseActive
                        )
                }

                // Precision 48-tick chronograph bezel
                ForEach(0..<48, id: \.self) { index in
                    let isMajor = index % 4 == 0
                    Capsule()
                        .fill(AppTheme.mutedInk.opacity(isMajor ? 0.24 : 0.10))
                        .frame(width: isMajor ? 1.5 : 1, height: isMajor ? 6 : 3.5)
                        .offset(y: -(radius + 11))
                        .rotationEffect(.degrees(Double(index) * 7.5))
                }

                Circle()
                    .stroke(AppTheme.subtleFill, lineWidth: 8)
                    .frame(width: dialSize, height: dialSize)

                Circle()
                    .trim(from: 0, to: manager.dialProgress)
                    .stroke(
                        ringGradient,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: dialSize, height: dialSize)
                    .rotationEffect(.degrees(-90))
                    .shadow(color: statusColor.opacity(manager.isRunning ? 0.35 : 0), radius: 8)
                    .animation(.easeOut(duration: 0.4), value: manager.dialProgress)
                    .animation(.easeInOut(duration: 0.25), value: manager.isPaused)

                if manager.isRunning {
                    let angle = Angle.degrees(Double(manager.dialProgress) * 360.0 - 90.0)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(statusColor, lineWidth: 2.5))
                        .shadow(color: statusColor.opacity(0.65), radius: 5)
                        .offset(
                            x: cos(angle.radians) * radius,
                            y: sin(angle.radians) * radius
                        )
                        .animation(.easeOut(duration: 0.4), value: manager.dialProgress)
                }

                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        ZStack {
                            if manager.isRunning && !manager.isPaused {
                                Circle()
                                    .fill(statusColor.opacity(0.35))
                                    .frame(width: 12, height: 12)
                                    .scaleEffect(pulseActive ? 1.35 : 0.7)
                                    .opacity(pulseActive ? 0.0 : 0.8)
                                    .animation(
                                        .easeOut(duration: 1.4).repeatForever(autoreverses: false),
                                        value: pulseActive
                                    )
                            }
                            Circle()
                                .fill(statusColor)
                                .frame(width: 6, height: 6)
                        }
                        Text(statusText.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(statusColor)
                            .accessibilityIdentifier("autowalk.statusLabel")
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(statusColor.opacity(0.11)))

                    Text(manager.formattedTime(manager.displaySeconds))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityIdentifier("autowalk.countdown")

                    if manager.isRunning {
                        let injected = Int(manager.totalStepsInjected.rounded()).formatted(.number)
                        Text(lang.t("+\(injected) steps", zhHant: "+\(injected) 步"))
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(AppTheme.accent)
                            .accessibilityIdentifier("autowalk.injectedSteps")
                    } else {
                        let target = manager.projectedTotalSteps.formatted(.number)
                        Text(lang.t("\(target) target steps", zhHant: "目標 \(target) 步"))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.mutedInk)
                            .accessibilityIdentifier("autowalk.targetSteps")
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)

            if let finish = estimatedFinishText {
                HStack(spacing: 5) {
                    Image(systemName: "clock")
                        .font(.system(size: 11, weight: .medium))
                    Text(finish)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                }
                .foregroundStyle(AppTheme.mutedInk)
                .padding(.top, 2)
            }
        }
        .fancyCard(cornerRadius: 26, padding: 16, highlightTint: manager.isRunning ? statusColor : nil)
        .onAppear { pulseActive = true }
    }
}
