import SwiftUI

struct AutoWalkView: View {
    @Environment(\.appLanguage) private var lang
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
                            Text(lang.t("Auto Walk", zhHant: "自動步行"))
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.ink)
                            Text(lang.t("Gradual background step simulation", zhHant: "在背景平滑模擬步行步數"))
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
                    presentToast(lang.t("Saved \"\(preset.name)\"", zhHant: "已儲存「\(preset.name)」"))
                }
                return result
            }
            .presentationDetents([.large])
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
                    presentToast(lang.t("Updated \"\(updated.name)\"", zhHant: "已更新「\(updated.name)」"))
                }
                return result
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(lang.t("Done", zhHant: "完成")) { focusedField = nil }
                    .fontWeight(.semibold)
            }
        }
        .alert(lang.t("Stop Auto Walk?", zhHant: "停止自動步行？"), isPresented: $showStopConfirmation) {
            Button(lang.t("Keep Walking", zhHant: "繼續步行"), role: .cancel) {}
            Button(lang.t("Stop Walk", zhHant: "停止步行"), role: .destructive) {
                let saved = manager.stopWalk()
                let summary =
                    saved > 0
                    ? lang.t(
                        "Walk stopped · \(saved.formatted(.number)) steps saved",
                        zhHant: "已停止步行 · 已寫入 \(saved.formatted(.number)) 步"
                    )
                    : lang.t("Walk stopped", zhHant: "已停止步行")
                presentToast(summary)
            }
        } message: {
            let logged = Int(manager.actuallyInjectedToHealthKit.rounded())
            if logged > 0 {
                Text(
                    lang.t(
                        "\(logged.formatted(.number)) steps already saved to Apple Health will remain recorded.",
                        zhHant: "已寫入 Apple 健康的 \(logged.formatted(.number)) 步將會保留。"
                    )
                )
            } else {
                Text(lang.t("End the current Auto Walk session?", zhHant: "確定要結束目前的自動步行嗎？"))
            }
        }
        .alert(lang.t("Safeguard Triggered", zhHant: "已觸發安全防護"), isPresented: $manager.showAlert) {
            Button(lang.t("OK", zhHant: "好"), role: .cancel) {}
        } message: {
            Text(manager.alertMessage)
        }
        .alert(lang.t("Approaching Limit", zhHant: "接近每日上限"), isPresented: $manager.showWarningAlert) {
            Button(lang.t("Continue Walking", zhHant: "繼續步行")) {
                manager.resumeFromWarning()
            }
            Button(lang.t("Stop Timer", zhHant: "停止計時"), role: .cancel) {
                manager.stopWalk()
            }
        } message: {
            Text(manager.warningMessage)
        }
    }

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                SectionHeaderLabel(title: lang.t("Presets", zhHant: "步行預設"))
                Spacer()

                if !manager.isRunning {
                    if isEditingPresets {
                        Button {
                            tapHapticCount += 1
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                presetStore.restoreDefaults()
                            }
                            presentToast(lang.t("Default presets restored", zhHant: "已還原預設值"))
                        } label: {
                            Text(lang.t("Reset", zhHant: "重設"))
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
                            Text(isEditingPresets ? lang.t("Done", zhHant: "完成") : lang.t("Edit", zhHant: "編輯"))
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
                            Text(lang.t("Add", zhHant: "新增"))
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
                    Text(lang.t("No saved presets yet.", zhHant: "尚無已儲存的預設。"))
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(AppTheme.mutedInk)
                    Spacer()
                    Button(lang.t("Restore Defaults", zhHant: "還原預設值")) {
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
        let displayName = lang.localizedWalkPresetName(preset.name)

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
                        Text(displayName)
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(
                                isSelected ? AppTheme.ctaForeground : AppTheme.ink
                            )
                            .lineLimit(1)
                        Text(
                            lang.t(
                                "\(preset.minutes)m · \(preset.pace) spm",
                                zhHant: "\(preset.minutes) 分 · \(preset.pace) 步/分"
                            )
                        )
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
                        Label(lang.t("Edit Preset", zhHant: "編輯預設"), systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            presetStore.removePreset(id: preset.id)
                        }
                        presentToast(lang.t("Removed \"\(displayName)\"", zhHant: "已移除「\(displayName)」"))
                    } label: {
                        Label(lang.t("Delete Preset", zhHant: "刪除預設"), systemImage: "trash")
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
                    presentToast(lang.t("Removed \"\(displayName)\"", zhHant: "已移除「\(displayName)」"))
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
                .accessibilityLabel(lang.t("Delete \(displayName) preset", zhHant: "刪除\(displayName)預設"))
                .accessibilityIdentifier("autowalk.preset.delete.\(slug)")
            }
        }
    }

    private var parametersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeaderLabel(title: lang.t("Parameters", zhHant: "步行參數"))

            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 10) {
                        IconBadge(systemName: "clock", tint: AppTheme.accent, size: 30)
                        Text(lang.t("Duration", zhHant: "時長"))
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
                        Text(lang.t("min", zhHant: "分"))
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
                        Text(lang.t("Pace", zhHant: "步頻"))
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
                        Text(lang.t("spm", zhHant: "步/分"))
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
                            Text(lang.t("Humanize Pace", zhHant: "擬真步頻"))
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(AppTheme.ink)
                            Text(lang.t("±15% natural batch variance", zhHant: "每批次 ±15% 自然波動"))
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
                    Text(lang.t("Estimated Total", zhHant: "預估總步數"))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppTheme.mutedInk)
                    Spacer()
                    Text(
                        lang.t(
                            "\(manager.projectedTotalSteps.formatted(.number)) steps",
                            zhHant: "\(manager.projectedTotalSteps.formatted(.number)) 步"
                        )
                    )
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
                        Text(lang.t("Start Walk", zhHant: "開始步行"))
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
                        Text(manager.isPaused ? lang.t("Resume", zhHant: "繼續") : lang.t("Pause", zhHant: "暫停"))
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
                        Text(lang.t("Stop", zhHant: "停止"))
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
