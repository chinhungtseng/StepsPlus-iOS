import SwiftUI

struct AutoWalkView: View {
    @Bindable private var manager = AutoWalkManager.shared
    @Bindable private var presetStore = WalkPresetStore.shared
    @AppStorage(AppSettingsKey.humanizeData) private var humanizeData = true

    @State private var showStopConfirmation = false
    @State private var showToast = false
    @State private var toastMessage = ""
    @State private var toastDismissTask: Task<Void, Never>?
    @State private var tapHapticCount = 0
    @State private var isEditingPresets = false
    @State private var showAddPresetSheet = false
    @State private var presetBeingEdited: WalkPreset?
    @FocusState private var focusedField: ConfigField?

    private enum ConfigField {
        case minutes
        case rate
    }

    private var ambientTint: Color {
        if !manager.isRunning { return AppTheme.accent }
        return manager.isPaused ? AppTheme.warning : AppTheme.accent
    }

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

                    presetsSection

                    parametersSection

                    actionButtonsSection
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
        .onChange(of: manager.isRunning) { _, running in
            if running {
                isEditingPresets = false
            }
        }
        .sheet(isPresented: $showAddPresetSheet) {
            WalkPresetEditorSheet(
                defaultMinutes: manager.minutesString.isEmpty ? "30" : manager.minutesString,
                defaultPace: manager.stepsPerMinuteString.isEmpty ? "100" : manager.stepsPerMinuteString
            ) { name, icon, minutesText, paceText in
                let result = presetStore.addPreset(
                    name: name,
                    icon: icon,
                    minutesText: minutesText,
                    paceText: paceText
                )
                if case .success(let preset) = result {
                    manager.minutesString = preset.minutesString
                    manager.stepsPerMinuteString = preset.paceString
                    presentToast("Saved \"\(preset.name)\"")
                }
                return result
            }
            .presentationDetents([.large, .fraction(0.75)])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $presetBeingEdited) { preset in
            WalkPresetEditorSheet(editingPreset: preset) { name, icon, minutesText, paceText in
                let result = presetStore.updatePreset(
                    id: preset.id,
                    name: name,
                    icon: icon,
                    minutesText: minutesText,
                    paceText: paceText
                )
                if case .success(let updated) = result {
                    manager.minutesString = updated.minutesString
                    manager.stepsPerMinuteString = updated.paceString
                    presentToast("Updated \"\(updated.name)\"")
                }
                return result
            }
            .presentationDetents([.large, .fraction(0.75)])
            .presentationDragIndicator(.visible)
        }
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

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                SectionHeaderLabel(title: "Presets")
                Spacer()

                if !manager.isRunning {
                    if isEditingPresets {
                        Button {
                            tapHapticCount += 1
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                presetStore.restoreDefaults()
                            }
                            presentToast("Default presets restored")
                        } label: {
                            Text("Reset")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(AppTheme.mutedInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(AppTheme.subtleFill))
                        }
                        .buttonStyle(ScalePressButtonStyle())
                        .accessibilityIdentifier("autowalk.presets.restoreButton")
                    }

                    if !presetStore.presets.isEmpty {
                        Button {
                            tapHapticCount += 1
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                isEditingPresets.toggle()
                            }
                        } label: {
                            Text(isEditingPresets ? "Done" : "Edit")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(isEditingPresets ? AppTheme.accent : AppTheme.mutedInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(
                                            isEditingPresets
                                                ? AppTheme.accent.opacity(0.12) : AppTheme.subtleFill
                                        )
                                )
                        }
                        .buttonStyle(ScalePressButtonStyle())
                        .accessibilityIdentifier("autowalk.presets.editButton")
                    }

                    Button {
                        tapHapticCount += 1
                        focusedField = nil
                        isEditingPresets = false
                        showAddPresetSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                            Text("Add")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(AppTheme.accent.opacity(0.12)))
                    }
                    .buttonStyle(ScalePressButtonStyle())
                    .disabled(presetStore.presets.count >= WalkPresetStore.maxPresetCount)
                    .accessibilityIdentifier("autowalk.presets.addButton")
                }
            }

            if presetStore.presets.isEmpty {
                HStack(spacing: 12) {
                    Text("No saved presets yet.")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(AppTheme.mutedInk)
                    Spacer()
                    Button("Restore Defaults") {
                        tapHapticCount += 1
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            presetStore.restoreDefaults()
                        }
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .disabled(manager.isRunning)
                }
                .fancyCard(cornerRadius: 16, padding: 14)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(presetStore.presets) { preset in
                            presetChip(preset)
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 2)
                }
            }
        }
    }

    private func presetChip(_ preset: WalkPreset) -> some View {
        let isSelected =
            !isEditingPresets
            && manager.minutesString == preset.minutesString
            && manager.stepsPerMinuteString == preset.paceString
        let slug = preset.name.lowercased()

        return ZStack(alignment: .topTrailing) {
            Button {
                tapHapticCount += 1
                if isEditingPresets {
                    presetBeingEdited = preset
                } else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        manager.minutesString = preset.minutesString
                        manager.stepsPerMinuteString = preset.paceString
                    }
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
                            .lineLimit(1)
                        Text("\(preset.minutes)m · \(preset.pace) spm")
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
                            isEditingPresets
                                ? AppTheme.accent.opacity(0.45)
                                : (isSelected ? Color.clear : AppTheme.border),
                            lineWidth: 1
                        )
                )
                .opacity(manager.isRunning ? 0.45 : 1.0)
            }
            .buttonStyle(ScalePressButtonStyle())
            .disabled(manager.isRunning)
            .accessibilityIdentifier("autowalk.preset.\(slug)")
            .contextMenu {
                if !manager.isRunning {
                    Button {
                        presetBeingEdited = preset
                    } label: {
                        Label("Edit Preset", systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            presetStore.removePreset(id: preset.id)
                        }
                        presentToast("Removed \"\(preset.name)\"")
                    } label: {
                        Label("Delete Preset", systemImage: "trash")
                    }
                }
            }

            if isEditingPresets && !manager.isRunning {
                Button {
                    tapHapticCount += 1
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        presetStore.removePreset(id: preset.id)
                        if presetStore.presets.isEmpty {
                            isEditingPresets = false
                        }
                    }
                    presentToast("Removed \"\(preset.name)\"")
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(AppTheme.destructive))
                        .shadow(color: Color.black.opacity(0.18), radius: 3, x: 0, y: 1)
                }
                .buttonStyle(ScalePressButtonStyle())
                .offset(x: 6, y: -6)
                .accessibilityLabel("Delete \(preset.name) preset")
                .accessibilityIdentifier("autowalk.preset.delete.\(slug)")
            }
        }
    }

    private var parametersSection: some View {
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

                Toggle(isOn: $humanizeData) {
                    HStack(spacing: 10) {
                        IconBadge(systemName: "waveform.path.ecg", tint: AppTheme.accentSecondary, size: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Humanize Pace")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(AppTheme.ink)
                            Text("±15% natural batch variance")
                                .font(.system(size: 11.5))
                                .foregroundStyle(AppTheme.mutedInk)
                        }
                    }
                }
                .tint(AppTheme.accent)
                .padding(.vertical, 8)
                .accessibilityIdentifier("autowalk.humanizeToggle")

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
    }

    private var actionButtonsSection: some View {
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
