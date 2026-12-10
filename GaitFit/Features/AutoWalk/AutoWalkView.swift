import SwiftUI

struct AutoWalkView: View {
    @Bindable private var manager = AutoWalkManager.shared

    @State private var showStopConfirmation = false
    @State private var showToast = false
    @State private var toastMessage = ""
    @State private var toastDismissTask: Task<Void, Never>?
    @State private var tapHapticCount = 0
    @FocusState private var focusedField: ConfigField?

    private enum ConfigField {
        case minutes
        case rate
    }

    private var ambientTint: Color {
        if !manager.isRunning { return AppTheme.accent }
        return manager.isPaused ? AppTheme.warning : AppTheme.accent
    }

    struct WalkPreset: Hashable {
        let name: String
        let icon: String
        let minutes: String
        let rate: String
    }

    private let quickPresets: [WalkPreset] = [
        WalkPreset(name: "Stroll", icon: "figure.walk", minutes: "30", rate: "85"),
        WalkPreset(name: "Brisk", icon: "figure.walk.motion", minutes: "45", rate: "115"),
        WalkPreset(name: "Jog", icon: "figure.run", minutes: "30", rate: "140"),
        WalkPreset(name: "Pikmin", icon: "leaf.fill", minutes: "60", rate: "110"),
    ]

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: ambientTint)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Auto Walk")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.ink)
                            Text("Gradual background step simulation")
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.mutedInk)
                        }
                        Spacer()
                        ThemeToggleButton()
                    }
                    .padding(.top, 10)

                    ChronographDialView(manager: manager)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Presets")

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(quickPresets, id: \.name) { preset in
                                    let isSelected =
                                        (manager.minutesString == preset.minutes
                                            && manager.stepsPerMinuteString == preset.rate)
                                    Button {
                                        tapHapticCount += 1
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                            manager.minutesString = preset.minutes
                                            manager.stepsPerMinuteString = preset.rate
                                        }
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: preset.icon)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(
                                                    isSelected ? AppTheme.ctaForeground : AppTheme.accent
                                                )
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(preset.name)
                                                    .font(.system(size: 13.5, weight: .bold))
                                                    .foregroundStyle(
                                                        isSelected ? AppTheme.ctaForeground : AppTheme.ink
                                                    )
                                                Text("\(preset.minutes)m · \(preset.rate) spm")
                                                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                                                    .foregroundStyle(
                                                        isSelected
                                                            ? AppTheme.ctaForeground.opacity(0.75)
                                                            : AppTheme.mutedInk
                                                    )
                                            }
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 9)
                                        .background(
                                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                                .fill(isSelected ? AppTheme.ctaBackground : AppTheme.surface)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                                .strokeBorder(
                                                    isSelected ? Color.clear : AppTheme.border,
                                                    lineWidth: 1
                                                )
                                        )
                                        .opacity(manager.isRunning ? 0.45 : 1.0)
                                    }
                                    .buttonStyle(ScalePressButtonStyle())
                                    .disabled(manager.isRunning)
                                    .accessibilityIdentifier("autowalk.preset.\(preset.name.lowercased())")
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Parameters")

                        VStack(spacing: 0) {
                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "clock", tint: AppTheme.accent, size: 30)
                                    Text("Duration")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                Spacer()
                                HStack(spacing: 6) {
                                    TextField("30", text: $manager.minutesString)
                                        .keyboardType(.numberPad)
                                        .focused($focusedField, equals: .minutes)
                                        .multilineTextAlignment(.trailing)
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .frame(width: 68)
                                        .disabled(manager.isRunning)
                                        .accessibilityIdentifier("autowalk.durationField")
                                    Text("min")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(AppTheme.mutedInk)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(AppTheme.subtleFill)
                                )
                            }
                            .padding(.vertical, 8)

                            Divider().overlay(AppTheme.hairline)

                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "speedometer", tint: AppTheme.accentSecondary, size: 30)
                                    Text("Pace")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                Spacer()
                                HStack(spacing: 6) {
                                    TextField("100", text: $manager.stepsPerMinuteString)
                                        .keyboardType(.numberPad)
                                        .focused($focusedField, equals: .rate)
                                        .multilineTextAlignment(.trailing)
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .frame(width: 68)
                                        .disabled(manager.isRunning)
                                        .accessibilityIdentifier("autowalk.paceField")
                                    Text("spm")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(AppTheme.mutedInk)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(AppTheme.subtleFill)
                                )
                            }
                            .padding(.vertical, 8)

                            Divider().overlay(AppTheme.hairline)

                            HStack {
                                Text("Estimated Total")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(AppTheme.mutedInk)
                                Spacer()
                                Text("\(manager.projectedTotalSteps.formatted(.number)) steps")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .contentTransition(.numericText())
                                    .foregroundStyle(
                                        manager.projectedTotalSteps > 0 ? AppTheme.accent : AppTheme.mutedInk
                                    )
                                    .accessibilityIdentifier("autowalk.estimatedTotal")
                            }
                            .padding(.top, 11)
                            .padding(.bottom, 2)
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    HStack(spacing: 12) {
                        if !manager.isRunning {
                            Button {
                                focusedField = nil
                                tapHapticCount += 1
                                manager.startWalk()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text("Start Walk")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(
                                    manager.projectedTotalSteps > 0 ? Color.white : AppTheme.mutedInk
                                )
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(
                                            manager.projectedTotalSteps > 0
                                                ? AnyShapeStyle(AppTheme.accentGradient)
                                                : AnyShapeStyle(AppTheme.subtleFill)
                                        )
                                )
                                .shadow(
                                    color: manager.projectedTotalSteps > 0
                                        ? AppTheme.accent.opacity(0.32)
                                        : .clear,
                                    radius: 14,
                                    x: 0,
                                    y: 6
                                )
                            }
                            .buttonStyle(ScalePressButtonStyle())
                            .disabled(manager.projectedTotalSteps <= 0)
                            .accessibilityIdentifier("autowalk.startButton")
                        } else {
                            Button {
                                tapHapticCount += 1
                                manager.togglePause()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: manager.isPaused ? "play.fill" : "pause.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(manager.isPaused ? "Resume" : "Pause")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(manager.isPaused ? Color.white : AppTheme.ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(
                                            manager.isPaused
                                                ? AnyShapeStyle(AppTheme.accentGradient)
                                                : AnyShapeStyle(AppTheme.surface)
                                        )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(
                                            manager.isPaused ? Color.clear : AppTheme.border,
                                            lineWidth: 1
                                        )
                                )
                            }
                            .buttonStyle(ScalePressButtonStyle())
                            .accessibilityIdentifier("autowalk.pauseResumeButton")

                            Button {
                                tapHapticCount += 1
                                showStopConfirmation = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "stop.fill")
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("Stop")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(AppTheme.destructive)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(AppTheme.destructive.opacity(0.12))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(AppTheme.destructive.opacity(0.22), lineWidth: 1)
                                )
                            }
                            .buttonStyle(ScalePressButtonStyle())
                            .accessibilityIdentifier("autowalk.stopButton")
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
            }
            .scrollDismissesKeyboard(.interactively)

            if showToast {
                FloatingToastPill(message: toastMessage)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 12)
                    .zIndex(1)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: tapHapticCount)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
                    .fontWeight(.semibold)
            }
        }
        .alert("Stop Auto Walk?", isPresented: $showStopConfirmation) {
            Button("Keep Walking", role: .cancel) {}
            Button("Stop Walk", role: .destructive) {
                let saved = manager.stopWalk()
                let summary =
                    saved > 0
                    ? "Walk stopped · \(saved.formatted(.number)) steps saved"
                    : "Walk stopped"
                presentToast(summary)
            }
        } message: {
            let logged = Int(manager.actuallyInjectedToHealthKit.rounded())
            if logged > 0 {
                Text("\(logged.formatted(.number)) steps already saved to Apple Health will remain recorded.")
            } else {
                Text("End the current Auto Walk session?")
            }
        }
        .alert("Safeguard Triggered", isPresented: $manager.showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(manager.alertMessage)
        }
        .alert("Approaching Limit", isPresented: $manager.showWarningAlert) {
            Button("Continue Walking") {
                manager.resumeFromWarning()
            }
            Button("Stop Timer", role: .cancel) {
                manager.stopWalk()
            }
        } message: {
            Text(manager.warningMessage)
        }
    }

    private func presentToast(_ message: String) {
        toastMessage = message
        toastDismissTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showToast = true }
        toastDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showToast = false }
        }
    }
}
