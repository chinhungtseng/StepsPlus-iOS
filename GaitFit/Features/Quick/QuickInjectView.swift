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
    @State private var useCustomDateTime: Bool
    @State private var selectedDateTime: Date
    @State private var isDatePickerExpanded = false
    @State private var ignoreNextDateSync = false
    @State private var spreadMode: StepSpreadMode = .instant
    @State private var autoResetDateToNow = true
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

    init() {
        #if DEBUG
            let prefix = "--uitesting-backdate-days="
            if let arg = ProcessInfo.processInfo.arguments.first(where: { $0.hasPrefix(prefix) }),
                let days = Int(arg.dropFirst(prefix.count)),
                days > 0
            {
                let target =
                    Calendar.current.date(byAdding: .day, value: -days, to: Date())
                    ?? Date().addingTimeInterval(TimeInterval(-days * 86_400))
                _useCustomDateTime = State(initialValue: true)
                _selectedDateTime = State(initialValue: target)
                return
            }
        #endif
        _useCustomDateTime = State(initialValue: false)
        _selectedDateTime = State(initialValue: Date())
    }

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
                            Text(isAdding ? lang.str(.quickSubtitleAdd) : lang.str(.quickSubtitleDeduct))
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
                                    Text(lang.str(.todayBadge))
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
                                        Text(lang.str(.stepsUnit))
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
                            title: lang.str(.addSteps),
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
                            title: lang.str(.deduct),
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

                    if isAdding {
                        dateTimeSection
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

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
        .onChange(of: isAdding) { _, adding in
            if !adding {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isDatePickerExpanded = false
                }
            }
        }
        .sheet(isPresented: $showAddPresetSheet) {
            QuickPresetEditorSheet(maxAmount: maxSingleInjection) { text in
                let result = presetStore.addPreset(text: text)
                if case .success(let added) = result {
                    presentToast(L10n.savedQuickPreset(added, language: lang))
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
                    presentToast(L10n.updatedQuickPreset(updated, language: lang))
                }
                return result
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSingleCapSheet) {
            CustomStepCapSheet(
                navigationTitle: lang.str(.singleInjectionLimit),
                headerLabel: lang.str(.customAmountMaxHeader),
                currentLimit: maxSingleInjection,
                allowedRange: AppSettingsBounds.maxSingleInjectionRange,
                saveButtonTitle: lang.str(.saveLimit),
                identifierPrefix: "quick.customCap"
            ) { updatedLimit in
                maxSingleInjection = updatedLimit
                presentToast(L10n.maxSetToast(updatedLimit, language: lang))
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(lang.str(.done)) { isCustomFieldFocused = false }
                    .fontWeight(.semibold)
            }
        }
        .alert(lang.str(.confirmAction), isPresented: $showConfirmation) {
            Button(lang.str(.cancel), role: .cancel) {}
            Button(
                isAdding ? lang.str(.add) : lang.str(.deduct),
                role: isAdding ? .none : .destructive
            ) {
                executeAction()
            }
        } message: {
            if isAdding && useCustomDateTime {
                Text(
                    L10n.confirmAddAtDateMessage(
                        steps: Int(pendingSteps),
                        date: selectedDateTime,
                        language: lang
                    )
                )
            } else {
                Text(L10n.confirmActionMessage(isAdding: isAdding, steps: Int(pendingSteps), language: lang))
            }
        }
        .alert(lang.str(.notice), isPresented: $showResultAlert) {
            Button(lang.str(.ok), role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private var dateTimeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    tapHapticCount += 1
                    isCustomFieldFocused = false
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        if !isDatePickerExpanded && !useCustomDateTime {
                            ignoreNextDateSync = true
                            selectedDateTime = Date()
                        }
                        isDatePickerExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: useCustomDateTime ? "calendar.badge.clock" : "clock")
                            .font(.system(size: 12, weight: .semibold))
                        Text(whenPillTitle)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                        Image(systemName: isDatePickerExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(useCustomDateTime ? AppTheme.accent : AppTheme.mutedInk)
                    }
                    .foregroundStyle(useCustomDateTime ? AppTheme.accent : AppTheme.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule().fill(
                            useCustomDateTime
                                ? AppTheme.accent.opacity(0.12)
                                : AppTheme.surface
                        )
                    )
                    .overlay(
                        Capsule().strokeBorder(
                            useCustomDateTime
                                ? AppTheme.accent.opacity(0.45)
                                : AppTheme.border,
                            lineWidth: 1
                        )
                    )
                }
                .buttonStyle(ScalePressButtonStyle())
                .disabled(isProcessing)
                .accessibilityIdentifier("quick.whenPill")

                if useCustomDateTime {
                    Button {
                        tapHapticCount += 1
                        resetDateTimeToNow()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10, weight: .bold))
                            Text(lang.str(.quickResetToNow))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(AppTheme.mutedInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(AppTheme.subtleFill))
                    }
                    .buttonStyle(ScalePressButtonStyle())
                    .disabled(isProcessing)
                    .accessibilityIdentifier("quick.whenReset")
                }

                Spacer()
            }

            if isDatePickerExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    DatePicker(
                        lang.str(.quickTargetDateTime),
                        selection: $selectedDateTime,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                    .tint(AppTheme.accent)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                    .onChange(of: selectedDateTime) { _, _ in
                        if ignoreNextDateSync {
                            ignoreNextDateSync = false
                            return
                        }
                        if !useCustomDateTime {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                useCustomDateTime = true
                            }
                        }
                    }
                    .accessibilityIdentifier("quick.whenDatePicker")

                    Divider().overlay(AppTheme.hairline)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(lang.str(.quickSpreadLabel))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(AppTheme.ink)
                            Spacer()
                            HStack(spacing: 4) {
                                spreadOptionButton(
                                    title: lang.str(.quickSpreadInstant),
                                    mode: .instant,
                                    identifier: "quick.when.spread.instant"
                                )
                                spreadOptionButton(
                                    title: lang.str(.quickSpreadNaturalWalk),
                                    mode: .naturalWalk,
                                    identifier: "quick.when.spread.naturalWalk"
                                )
                            }
                            .padding(3)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(AppTheme.subtleFill)
                            )
                        }

                        Text(
                            spreadMode == .instant
                                ? lang.str(.quickSpreadInstantCaption)
                                : lang.str(.quickSpreadNaturalWalkCaption)
                        )
                        .font(.system(size: 11.5))
                        .foregroundStyle(AppTheme.mutedInk)
                    }

                    Divider().overlay(AppTheme.hairline)

                    Toggle(isOn: $autoResetDateToNow) {
                        Text(lang.str(.quickAutoResetToNow))
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(AppTheme.ink)
                    }
                    .tint(AppTheme.accent)
                    .accessibilityIdentifier("quick.when.autoResetToggle")
                }
                .fancyCard(
                    cornerRadius: 18,
                    padding: 14,
                    highlightTint: useCustomDateTime ? AppTheme.accent : nil
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var whenPillTitle: String {
        guard useCustomDateTime else {
            return lang.str(.quickWhenNow)
        }
        return selectedDateTime.formatted(
            Date.FormatStyle(date: .abbreviated, time: .shortened).locale(lang.locale)
        )
    }

    private func spreadOptionButton(title: String, mode: StepSpreadMode, identifier: String) -> some View {
        let selected = spreadMode == mode
        return Button {
            tapHapticCount += 1
            withAnimation(.easeInOut(duration: 0.2)) {
                spreadMode = mode
                if mode == .naturalWalk {
                    useCustomDateTime = true
                }
            }
        } label: {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(selected ? Color.white : AppTheme.mutedInk)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                        .fill(selected ? AnyShapeStyle(AppTheme.accentGradient) : AnyShapeStyle(Color.clear))
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private func resetDateTimeToNow() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
            ignoreNextDateSync = true
            useCustomDateTime = false
            isDatePickerExpanded = false
            spreadMode = .instant
            selectedDateTime = Date()
        }
    }

    private var quickPresetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionHeaderLabel(title: lang.str(.quickPresets))
                    .accessibilityIdentifier("quick.presets.header")
                Spacer()

                if !isProcessing {
                    if isEditingPresets {
                        Button {
                            tapHapticCount += 1
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                presetStore.restoreDefaults()
                            }
                            presentToast(lang.str(.defaultsRestored))
                        } label: {
                            Text(lang.str(.reset))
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
                            Text(isEditingPresets ? lang.str(.done) : lang.str(.edit))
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
                            Text(lang.str(.add))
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
                    Text(lang.str(.noSavedPresets))
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(AppTheme.mutedInk)
                    Spacer()
                    Button(lang.str(.restoreDefaults)) {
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

                    Text(lang.str(.stepsUnit))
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
                        Label(lang.str(.editPreset), systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            presetStore.removePreset(steps)
                        }
                        presentToast(L10n.removedQuickPreset(steps, language: lang))
                    } label: {
                        Label(lang.str(.deletePreset), systemImage: "trash")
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
                    presentToast(L10n.removedQuickPreset(steps, language: lang))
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
                .accessibilityLabel(L10n.deleteQuickPresetLabel(steps, language: lang))
                .accessibilityIdentifier("quick.preset.delete.\(steps)")
            }
        }
    }

    private var customAmountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionHeaderLabel(title: lang.str(.customAmount))
                Spacer()
                Button {
                    tapHapticCount += 1
                    isCustomFieldFocused = false
                    showSingleCapSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Text(L10n.maxCap(maxSingleInjection, language: lang))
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

                    TextField(L10n.upTo(maxSingleInjection, language: lang), text: $customStepsString)
                        .keyboardType(.numberPad)
                        .focused($isCustomFieldFocused)
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .disabled(isProcessing)
                        .accessibilityIdentifier("quick.customField")

                    if !customStepsString.isEmpty {
                        Text(lang.str(.stepsUnit))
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
        .accessibilityAddTraits(selected ? .isSelected : [])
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

        let wasCustomDate = isAdding && useCustomDateTime
        let targetDate: Date? = wasCustomDate ? selectedDateTime : nil
        let activeSpread: StepSpreadMode = wasCustomDate ? spreadMode : .instant

        let handleResult: @MainActor (StepInjectionResult) -> Void = { result in
            isProcessing = false
            if result.success {
                if wasCustomDate && autoResetDateToNow {
                    resetDateTimeToNow()
                }
                if let warningText = result.warning {
                    alertMessage = warningText
                    showResultAlert = true
                } else {
                    presentToast(result.message ?? lang.str(.successFallback))
                    successHapticCount += 1
                }
            } else {
                alertMessage = result.message ?? lang.str(.unknownError)
                showResultAlert = true
            }
        }

        if isAdding {
            stepManager.injectSafely(
                steps: pendingSteps,
                at: targetDate,
                spreadMode: activeSpread,
                completion: handleResult
            )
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
