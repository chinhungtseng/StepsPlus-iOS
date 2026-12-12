import SwiftUI

struct QuickInjectView: View {
    @Environment(\.appLanguage) private var lang
    private var stepManager = StepManager.shared
    @Bindable private var presetStore = QuickPresetStore.shared

    @AppStorage(AppSettingsKey.enableDailyLimit) private var enableDailyLimit = true
    @AppStorage(AppSettingsKey.dailyStepLimit) private var dailyStepLimit = AppSettingsBounds.defaultDailyStepLimit
    @AppStorage(AppSettingsKey.maxSingleInjection)
    private var maxSingleInjection = AppSettingsBounds.defaultMaxSingleInjection

    @State private var isAdding = true
    @State private var isProcessing = false
    @State private var isEditingPresets = false
    @State private var showAddPresetSheet = false
    @State private var showSingleCapSheet = false
    @State private var presetBeingEdited: EditablePresetAmount?
    @State private var customStepsString = ""
    @State private var showConfirmation = false
    @State private var pendingSteps: Double = 0
    @State private var showResultAlert = false
    @State private var alertMessage = ""
    @State private var showToast = false
    @State private var toastMessage = ""
    @State private var toastDismissTask: Task<Void, Never>?
    @State private var tapHapticCount = 0
    @State private var successHapticCount = 0
    @FocusState private var isCustomFieldFocused: Bool
    @Namespace private var modeNamespace

    private struct EditablePresetAmount: Identifiable {
        let id: Int
        var amount: Int { id }
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    private var activeTint: Color {
        isAdding ? AppTheme.accent : AppTheme.destructive
    }

    private var dailyProgressRatio: Double {
        guard dailyStepLimit > 0 else { return 0 }
        return min(1.0, max(0.0, stepManager.todaySteps / Double(dailyStepLimit)))
    }

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: activeTint)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 15) {
                    // Header
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Bundle.main.appName)
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.ink)
                                .accessibilityIdentifier("quick.title")
                            Text(
                                isAdding
                                    ? lang.t("Instant Apple Health step control", zhHant: "即時管理 Apple 健康步數")
                                    : lang.t("Safely remove app-logged steps", zhHant: "安全扣除本 App 紀錄的步數")
                            )
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.mutedInk)
                        }

                        Spacer()

                        ThemeToggleButton()
                    }
                    .padding(.top, 8)

                    // Live Today Progress Banner
                    if stepManager.hasLoadedTodaySteps {
                        VStack(spacing: 10) {
                            HStack(alignment: .firstTextBaseline) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(AppTheme.accent)
                                        .frame(width: 7, height: 7)
                                    Text(lang.t("TODAY", zhHant: "今日"))
                                        .font(.system(size: 10, weight: .bold))
                                        .tracking(1.1)
                                        .foregroundStyle(AppTheme.mutedInk)
                                }

                                Spacer()

                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text(Int(stepManager.todaySteps.rounded()).formatted(.number))
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .monospacedDigit()
                                        .contentTransition(.numericText())
                                        .foregroundStyle(AppTheme.ink)
                                        .accessibilityIdentifier("quick.todaySteps")
                                    if enableDailyLimit {
                                        Text("/ \(dailyStepLimit.formatted(.number))")
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(AppTheme.mutedInk)
                                    } else {
                                        Text(lang.t("steps", zhHant: "步"))
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }

                            if enableDailyLimit {
                                MinimalProgressBar(
                                    progress: dailyProgressRatio,
                                    tint: dailyProgressRatio >= 0.95 ? AppTheme.warning : AppTheme.accent,
                                    secondaryTint: dailyProgressRatio >= 0.95
                                        ? AppTheme.destructive
                                        : AppTheme.accentSecondary,
                                    height: 5
                                )
                            }
                        }
                        .fancyCard(cornerRadius: 18, padding: 14)
                    }

                    // Matched-Geometry Sliding Mode Toggle
                    HStack(spacing: 4) {
                        modeButton(
                            title: lang.t("Add Steps", zhHant: "新增步數"),
                            symbol: "plus",
                            selected: isAdding,
                            tint: AppTheme.accent,
                            identifier: "quick.mode.add"
                        ) {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                isAdding = true
                            }
                        }
                        modeButton(
                            title: lang.t("Deduct", zhHant: "扣除"),
                            symbol: "minus",
                            selected: !isAdding,
                            tint: AppTheme.destructive,
                            identifier: "quick.mode.deduct"
                        ) {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                isAdding = false
                            }
                        }
                    }
                    .padding(4)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.subtleFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )

                    quickPresetsSection

                    customAmountSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 36)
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
        .sensoryFeedback(.success, trigger: successHapticCount)
        .task {
            await stepManager.refreshTodayTotalAsync()
        }
        .onChange(of: isProcessing) { _, processing in
            if processing {
                isEditingPresets = false
            }
        }
        .sheet(isPresented: $showAddPresetSheet) {
            QuickPresetEditorSheet(maxAmount: maxSingleInjection) { text in
                let result = presetStore.addPreset(text: text)
                if case .success(let added) = result {
                    presentToast(
                        lang.t(
                            "Saved \(added.formatted(.number)) preset",
                            zhHant: "已儲存 \(added.formatted(.number)) 步預設"
                        )
                    )
                }
                return result
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $presetBeingEdited) { editable in
            QuickPresetEditorSheet(editingAmount: editable.amount, maxAmount: maxSingleInjection) { text in
                let result = presetStore.updatePreset(oldAmount: editable.amount, newText: text)
                if case .success(let updated) = result {
                    presentToast(
                        lang.t(
                            "Updated to \(updated.formatted(.number))",
                            zhHant: "已更新為 \(updated.formatted(.number)) 步"
                        )
                    )
                }
                return result
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSingleCapSheet) {
            CustomStepCapSheet(
                navigationTitle: lang.t("Single Injection Limit", zhHant: "單次寫入上限"),
                headerLabel: lang.t("Custom Amount Maximum", zhHant: "自訂步數上限"),
                currentLimit: maxSingleInjection,
                allowedRange: AppSettingsBounds.maxSingleInjectionRange,
                saveButtonTitle: lang.t("Save Limit", zhHant: "儲存上限"),
                identifierPrefix: "quick.customCap"
            ) { updatedLimit in
                maxSingleInjection = updatedLimit
                presentToast(
                    lang.t(
                        "Max set to \(updatedLimit.formatted(.number))",
                        zhHant: "上限已設為 \(updatedLimit.formatted(.number)) 步"
                    )
                )
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(lang.t("Done", zhHant: "完成")) { isCustomFieldFocused = false }
                    .fontWeight(.semibold)
            }
        }
        .alert(lang.t("Confirm Action", zhHant: "確認操作"), isPresented: $showConfirmation) {
            Button(lang.t("Cancel", zhHant: "取消"), role: .cancel) {}
            Button(
                isAdding ? lang.t("Add", zhHant: "新增") : lang.t("Deduct", zhHant: "扣除"),
                role: isAdding ? .none : .destructive
            ) {
                executeAction()
            }
        } message: {
            let count = Int(pendingSteps).formatted(.number)
            Text(
                isAdding
                    ? lang.t(
                        "Are you sure you want to add \(count) steps?",
                        zhHant: "確定要新增 \(count) 步嗎？"
                    )
                    : lang.t(
                        "Are you sure you want to deduct \(count) steps?",
                        zhHant: "確定要扣除 \(count) 步嗎？"
                    )
            )
        }
        .alert(lang.t("Notice", zhHant: "提示"), isPresented: $showResultAlert) {
            Button(lang.t("OK", zhHant: "好"), role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private var quickPresetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionHeaderLabel(title: lang.t("Quick Presets", zhHant: "快速預設"))
                    .accessibilityIdentifier("quick.presets.header")
                Spacer()

                if !isProcessing {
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
                        .accessibilityIdentifier("quick.presets.restoreButton")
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
                        .accessibilityIdentifier("quick.presets.editButton")
                    }

                    Button {
                        tapHapticCount += 1
                        isCustomFieldFocused = false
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
                    .disabled(presetStore.presets.count >= QuickPresetStore.maxPresetCount)
                    .accessibilityIdentifier("quick.presets.addButton")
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
                    .disabled(isProcessing)
                }
                .fancyCard(cornerRadius: 16, padding: 14)
            } else {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(presetStore.presets, id: \.self) { steps in
                        presetCard(steps)
                    }
                }
                .padding(.top, isEditingPresets ? 4 : 0)
            }
        }
    }

    private func presetCard(_ steps: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                tapHapticCount += 1
                if isEditingPresets {
                    presetBeingEdited = EditablePresetAmount(id: steps)
                } else {
                    prepareForAction(steps: Double(steps))
                }
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        ZStack {
                            Circle()
                                .fill(activeTint.opacity(0.12))
                                .frame(width: 24, height: 24)
                            Image(systemName: isEditingPresets ? "pencil" : (isAdding ? "plus" : "minus"))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(isEditingPresets ? AppTheme.accent : activeTint)
                        }
                        Spacer()
                        Image(systemName: isAdding ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.mutedInk.opacity(0.55))
                    }

                    Text(steps.formatted(.number))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.ink)

                    Text(lang.t("steps", zhHant: "步"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(AppTheme.mutedInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fancyCard(
                    cornerRadius: 18,
                    padding: 13,
                    highlightTint: isEditingPresets ? AppTheme.accent : nil
                )
                .opacity(isProcessing ? 0.55 : 1.0)
            }
            .buttonStyle(ScalePressButtonStyle())
            .disabled(isProcessing)
            .accessibilityIdentifier("quick.preset.\(steps)")
            .contextMenu {
                if !isProcessing {
                    Button {
                        presetBeingEdited = EditablePresetAmount(id: steps)
                    } label: {
                        Label(lang.t("Edit Preset", zhHant: "編輯預設"), systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            presetStore.removePreset(steps)
                        }
                        presentToast(
                            lang.t(
                                "Removed \(steps.formatted(.number)) preset",
                                zhHant: "已移除 \(steps.formatted(.number)) 步預設"
                            )
                        )
                    } label: {
                        Label(lang.t("Delete Preset", zhHant: "刪除預設"), systemImage: "trash")
                    }
                }
            }

            if isEditingPresets && !isProcessing {
                Button {
                    tapHapticCount += 1
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        presetStore.removePreset(steps)
                        if presetStore.presets.isEmpty {
                            isEditingPresets = false
                        }
                    }
                    presentToast(
                        lang.t(
                            "Removed \(steps.formatted(.number)) preset",
                            zhHant: "已移除 \(steps.formatted(.number)) 步預設"
                        )
                    )
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(AppTheme.destructive))
                        .shadow(color: Color.black.opacity(0.18), radius: 3, x: 0, y: 1)
                }
                .buttonStyle(ScalePressButtonStyle())
                .offset(x: 6, y: -6)
                .accessibilityLabel(
                    lang.t(
                        "Delete \(steps.formatted(.number)) preset",
                        zhHant: "刪除 \(steps.formatted(.number)) 步預設"
                    )
                )
                .accessibilityIdentifier("quick.preset.delete.\(steps)")
            }
        }
    }

    private var customAmountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionHeaderLabel(title: lang.t("Custom Amount", zhHant: "自訂步數"))
                Spacer()
                Button {
                    tapHapticCount += 1
                    isCustomFieldFocused = false
                    showSingleCapSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Text(
                            lang.t(
                                "Max \(maxSingleInjection.formatted(.number))",
                                zhHant: "上限 \(maxSingleInjection.formatted(.number))"
                            )
                        )
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        Image(systemName: "pencil")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4.5)
                    .background(Capsule().fill(AppTheme.accent.opacity(0.11)))
                }
                .buttonStyle(ScalePressButtonStyle())
                .disabled(isProcessing)
                .accessibilityIdentifier("quick.customCap.editButton")
            }

            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Text(isAdding ? "+" : "−")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(activeTint)

                    TextField(
                        lang.t(
                            "Up to \(maxSingleInjection.formatted(.number))",
                            zhHant: "最高 \(maxSingleInjection.formatted(.number))"
                        ),
                        text: $customStepsString
                    )
                    .keyboardType(.numberPad)
                    .focused($isCustomFieldFocused)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .disabled(isProcessing)
                    .accessibilityIdentifier("quick.customField")

                    if !customStepsString.isEmpty {
                        Text(lang.t("steps", zhHant: "步"))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.subtleFill)
                )

                Button {
                    tapHapticCount += 1
                    isCustomFieldFocused = false
                    switch StepInputValidator.parseStepCount(
                        customStepsString,
                        maxCap: Double(maxSingleInjection),
                        clampToCap: false
                    ) {
                    case .success(let steps):
                        prepareForAction(steps: steps)
                        customStepsString = ""
                    case .failure(let error):
                        alertMessage = error.localizedDescription
                        showResultAlert = true
                    }
                } label: {
                    Group {
                        if isProcessing {
                            ProgressView()
                                .tint(AppTheme.ctaForeground)
                        } else {
                            Image(systemName: isAdding ? "arrow.up" : "arrow.down")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(
                                    customStepsString.isEmpty ? AppTheme.mutedInk : Color.white
                                )
                        }
                    }
                    .frame(width: 50, height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                (customStepsString.isEmpty && !isProcessing)
                                    ? AnyShapeStyle(AppTheme.subtleFill)
                                    : (isAdding
                                        ? AnyShapeStyle(AppTheme.accentGradient)
                                        : AnyShapeStyle(AppTheme.destructiveGradient))
                            )
                    )
                    .shadow(
                        color: (customStepsString.isEmpty && !isProcessing)
                            ? .clear
                            : activeTint.opacity(0.28),
                        radius: 10,
                        x: 0,
                        y: 4
                    )
                }
                .buttonStyle(ScalePressButtonStyle())
                .disabled(customStepsString.isEmpty || isProcessing)
                .accessibilityIdentifier("quick.customSubmit")
            }
            .fancyCard(
                cornerRadius: 20,
                padding: 12,
                highlightTint: isCustomFieldFocused ? activeTint : nil
            )
            .animation(.easeInOut(duration: 0.2), value: isCustomFieldFocused)
        }
    }

    private func modeButton(
        title: String,
        symbol: String,
        selected: Bool,
        tint: Color,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            tapHapticCount += 1
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(selected ? tint : AppTheme.mutedInk)
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(selected ? AppTheme.ink : AppTheme.mutedInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.surface)
                        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(AppTheme.borderLeading, lineWidth: 0.75)
                        )
                        .matchedGeometryEffect(id: "QuickModeThumb", in: modeNamespace)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(isProcessing)
        .accessibilityIdentifier(identifier)
    }

    private func prepareForAction(steps: Double) {
        let finalSteps = steps.rounded()
        if !finalSteps.isFinite || finalSteps <= 0 {
            alertMessage = StepValidationError.nonPositive.localizedDescription
            showResultAlert = true
            return
        }
        if isAdding && finalSteps > Double(maxSingleInjection) {
            alertMessage =
                StepValidationError.exceedsSingleInjectionCap(max: maxSingleInjection)
                .localizedDescription
            showResultAlert = true
            return
        }
        pendingSteps = finalSteps
        showConfirmation = true
    }

    private func executeAction() {
        guard !isProcessing else { return }
        isProcessing = true

        let handleResult: @MainActor (StepInjectionResult) -> Void = { result in
            isProcessing = false
            if result.success {
                if let warningText = result.warning {
                    alertMessage = warningText
                    showResultAlert = true
                } else {
                    presentToast(result.message ?? lang.t("Success!", zhHant: "操作成功！"))
                    successHapticCount += 1
                }
            } else {
                alertMessage = result.message ?? lang.t("An unknown error occurred.", zhHant: "發生未知錯誤。")
                showResultAlert = true
            }
        }

        if isAdding {
            stepManager.injectSafely(steps: pendingSteps, completion: handleResult)
        } else {
            stepManager.deduct(stepsToRemove: pendingSteps) { success, message in
                handleResult(StepInjectionResult(success: success, message: message, warning: nil))
            }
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
