import SwiftUI

struct EraseAppStepsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang
    private var stepManager = StepManager.shared

    let onErased: (EraseAppStepsOutcome) -> Void

    @State private var mode: StepEraseMode
    @State private var activePreset: StepErasePreset?
    @State private var selectedDay: Date
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var includeTime = false

    @State private var isLoadingPreview = true
    @State private var preview = AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: nil)
    @State private var isErasing = false
    @State private var showConfirmation = false
    @State private var errorAlertMessage = ""
    @State private var showErrorAlert = false
    @State private var tapHaptic = 0
    @State private var successHaptic = 0

    init(
        initialPreset: StepErasePreset = .today,
        onErased: @escaping (EraseAppStepsOutcome) -> Void
    ) {
        self.onErased = onErased
        let now = Date()
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: now)
        let presetRange = StepEraseRange.forPreset(initialPreset, now: now, calendar: calendar)

        switch initialPreset {
        case .today, .yesterday:
            _mode = State(initialValue: .singleDay)
            _selectedDay = State(initialValue: presetRange.start)
            _startDate = State(initialValue: presetRange.start)
            _endDate = State(initialValue: now)
        case .last7Days, .last30Days:
            _mode = State(initialValue: .dateRange)
            _selectedDay = State(initialValue: todayStart)
            _startDate = State(initialValue: presetRange.start)
            _endDate = State(initialValue: todayStart)
        }
        _activePreset = State(initialValue: initialPreset)
    }

    private var resolvedRange: StepEraseRange? {
        switch mode {
        case .singleDay:
            return StepEraseRange.forDay(selectedDay)
        case .dateRange:
            if includeTime {
                return StepEraseRange.forExactInterval(from: startDate, to: endDate)
            }
            return StepEraseRange.forDays(from: startDate, to: endDate)
        }
    }

    private var previewStepsInt: Int {
        Int(preview.totalSteps.rounded())
    }

    private var canErase: Bool {
        !isLoadingPreview && !isErasing && resolvedRange != nil && !preview.isEmpty && preview.errorMessage == nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.canvas.ignoresSafeArea()
                AmbientHeaderGlow(tint: AppTheme.destructive)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        quickPresetsSection
                        modeAndDateSection
                        previewSection
                        eraseActionSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle(lang.str(.eraseAppStepsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lang.str(.cancel)) {
                        dismiss()
                    }
                    .disabled(isErasing)
                    .accessibilityIdentifier("erase.cancelButton")
                }
            }
        }
        .task(id: resolvedRange) {
            await loadPreview()
        }
        .sensoryFeedback(.impact(weight: .light), trigger: tapHaptic)
        .sensoryFeedback(.success, trigger: successHaptic)
        .alert(lang.str(.eraseConfirmTitle), isPresented: $showConfirmation) {
            Button(lang.str(.cancel), role: .cancel) {}
            Button(lang.str(.eraseConfirmAction), role: .destructive) {
                Task { await performErase() }
            }
        } message: {
            Text(
                L10n.eraseConfirmMessage(
                    steps: previewStepsInt,
                    entryCount: preview.entryCount,
                    appName: Bundle.main.appName,
                    language: lang
                )
            )
        }
        .alert(lang.str(.notice), isPresented: $showErrorAlert) {
            Button(lang.str(.ok), role: .cancel) {}
        } message: {
            Text(errorAlertMessage)
        }
    }

    private var quickPresetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeaderLabel(title: lang.str(.eraseQuickPresets))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(StepErasePreset.allCases) { preset in
                        let selected = activePreset == preset
                        Button {
                            tapHaptic += 1
                            applyPreset(preset)
                        } label: {
                            Text(presetLabel(preset))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(selected ? Color.white : AppTheme.ink)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule().fill(
                                        selected
                                            ? AnyShapeStyle(AppTheme.destructiveGradient)
                                            : AnyShapeStyle(AppTheme.surface)
                                    )
                                )
                                .overlay(
                                    Capsule().strokeBorder(
                                        selected ? Color.clear : AppTheme.border,
                                        lineWidth: 1
                                    )
                                )
                        }
                        .buttonStyle(ScalePressButtonStyle())
                        .disabled(isErasing)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("erase.preset.\(preset.rawValue)")
                    }
                }
            }
        }
    }

    private var modeAndDateSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 4) {
                modeTabButton(
                    title: lang.str(.eraseModeSingleDay),
                    selected: mode == .singleDay,
                    identifier: "erase.mode.singleDay"
                ) {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        mode = .singleDay
                        activePreset = nil
                    }
                }
                modeTabButton(
                    title: lang.str(.eraseModePeriod),
                    selected: mode == .dateRange,
                    identifier: "erase.mode.dateRange"
                ) {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        mode = .dateRange
                        activePreset = nil
                        if endDate < startDate {
                            endDate = startDate
                        }
                    }
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.subtleFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )

            VStack(spacing: 14) {
                if mode == .singleDay {
                    DatePicker(
                        lang.str(.eraseSelectDay),
                        selection: $selectedDay,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                    .tint(AppTheme.destructive)
                    .onChange(of: selectedDay) { _, _ in
                        activePreset = nil
                    }
                    .accessibilityIdentifier("erase.singleDayPicker")
                } else {
                    DatePicker(
                        lang.str(.eraseFromLabel),
                        selection: $startDate,
                        in: ...Date(),
                        displayedComponents: includeTime ? [.date, .hourAndMinute] : [.date]
                    )
                    .datePickerStyle(.compact)
                    .tint(AppTheme.destructive)
                    .onChange(of: startDate) { _, newStart in
                        activePreset = nil
                        if endDate < newStart {
                            endDate = includeTime ? min(Date(), newStart.addingTimeInterval(3_600)) : newStart
                        }
                    }
                    .accessibilityIdentifier("erase.fromDatePicker")

                    Divider().overlay(AppTheme.hairline)

                    DatePicker(
                        lang.str(.eraseToLabel),
                        selection: $endDate,
                        in: ...Date(),
                        displayedComponents: includeTime ? [.date, .hourAndMinute] : [.date]
                    )
                    .datePickerStyle(.compact)
                    .tint(AppTheme.destructive)
                    .onChange(of: endDate) { _, _ in
                        activePreset = nil
                    }
                    .accessibilityIdentifier("erase.toDatePicker")

                    Divider().overlay(AppTheme.hairline)

                    Toggle(isOn: $includeTime.animation(.easeInOut(duration: 0.2))) {
                        HStack(spacing: 10) {
                            IconBadge(systemName: "clock.fill", tint: AppTheme.accent, size: 28)
                            Text(lang.str(.eraseIncludeTime))
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(AppTheme.ink)
                        }
                    }
                    .tint(AppTheme.accent)
                    .onChange(of: includeTime) { _, enabled in
                        activePreset = nil
                        if enabled {
                            let now = Date()
                            if endDate <= startDate {
                                endDate = min(now, startDate.addingTimeInterval(3_600))
                            }
                        }
                    }
                    .accessibilityIdentifier("erase.includeTimeToggle")
                }
            }
            .fancyCard(cornerRadius: 20, padding: 16)
        }
    }

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                if isLoadingPreview {
                    HStack(spacing: 10) {
                        ProgressView()
                            .tint(AppTheme.destructive)
                        Text(lang.str(.eraseScanningEntries))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                } else if resolvedRange == nil {
                    HStack(spacing: 10) {
                        IconBadge(systemName: "exclamationmark.triangle.fill", tint: AppTheme.warning, size: 32)
                        Text(lang.str(.eraseInvalidRange))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.warning)
                    }
                } else if let errorMessage = preview.errorMessage {
                    HStack(spacing: 10) {
                        IconBadge(systemName: "exclamationmark.triangle.fill", tint: AppTheme.warning, size: 32)
                        Text(errorMessage)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                } else if preview.isEmpty {
                    HStack(spacing: 12) {
                        IconBadge(systemName: "checkmark.circle.fill", tint: AppTheme.mutedInk, size: 34)
                        Text(lang.str(.eraseNoEntriesFound))
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(AppTheme.mutedInk)
                            .accessibilityIdentifier("erase.preview.empty")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                } else {
                    HStack(spacing: 12) {
                        IconBadge(systemName: "trash.fill", tint: AppTheme.destructive, size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.stepsCount(previewStepsInt, language: lang))
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .contentTransition(.numericText())
                                .foregroundStyle(AppTheme.ink)
                                .accessibilityIdentifier("erase.preview.steps")

                            Text(
                                L10n.eraseEntriesSummary(
                                    preview.entryCount,
                                    appName: Bundle.main.appName,
                                    language: lang
                                )
                            )
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(AppTheme.destructive)
                            .accessibilityIdentifier("erase.preview.entries")
                        }
                        Spacer()
                    }
                }
            }
            .fancyCard(
                cornerRadius: 20,
                padding: 16,
                highlightTint: (!isLoadingPreview && !preview.isEmpty && preview.errorMessage == nil)
                    ? AppTheme.destructive
                    : nil
            )

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.top, 2)
                Text(lang.str(.eraseScopeDisclaimer))
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)
        }
    }

    private var eraseActionSection: some View {
        Button {
            tapHaptic += 1
            showConfirmation = true
        } label: {
            HStack(spacing: 8) {
                if isErasing {
                    ProgressView()
                        .tint(Color.white)
                } else {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 14, weight: .bold))
                }
                Text(
                    canErase
                        ? L10n.eraseStepsCTA(previewStepsInt, language: lang)
                        : lang.str(.eraseConfirmAction)
                )
                .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .foregroundStyle(canErase ? Color.white : AppTheme.mutedInk)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        canErase
                            ? AnyShapeStyle(AppTheme.destructiveGradient)
                            : AnyShapeStyle(AppTheme.subtleFill)
                    )
            )
            .shadow(
                color: canErase ? AppTheme.destructive.opacity(0.28) : .clear,
                radius: 12,
                x: 0,
                y: 5
            )
        }
        .buttonStyle(ScalePressButtonStyle())
        .disabled(!canErase)
        .accessibilityIdentifier("erase.confirmButton")
    }

    private func modeTabButton(
        title: String,
        selected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            tapHaptic += 1
            action()
        } label: {
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(selected ? AppTheme.ink : AppTheme.mutedInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background {
                    if selected {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(AppTheme.surface)
                            .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 2)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(isErasing)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private func presetLabel(_ preset: StepErasePreset) -> String {
        switch preset {
        case .today: return lang.str(.erasePresetToday)
        case .yesterday: return lang.str(.erasePresetYesterday)
        case .last7Days: return lang.str(.erasePresetLast7Days)
        case .last30Days: return lang.str(.erasePresetLast30Days)
        }
    }

    private func applyPreset(_ preset: StepErasePreset) {
        let now = Date()
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: now)
        let range = StepEraseRange.forPreset(preset, now: now, calendar: calendar)

        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
            includeTime = false
            switch preset {
            case .today, .yesterday:
                mode = .singleDay
                selectedDay = range.start
            case .last7Days, .last30Days:
                mode = .dateRange
                startDate = range.start
                endDate = todayStart
            }
            activePreset = preset
        }
    }

    private func loadPreview() async {
        guard let range = resolvedRange else {
            isLoadingPreview = false
            preview = AppStepsRangePreview(entryCount: 0, totalSteps: 0, errorMessage: nil)
            return
        }
        isLoadingPreview = true
        let fetched = await stepManager.previewAppSteps(in: range)
        guard !Task.isCancelled else { return }
        preview = fetched
        isLoadingPreview = false
    }

    private func performErase() async {
        guard let range = resolvedRange, !isErasing else { return }
        isErasing = true
        let outcome = await stepManager.eraseAppSteps(in: range)
        isErasing = false

        if outcome.success {
            successHaptic += 1
            onErased(outcome)
            dismiss()
        } else {
            errorAlertMessage = outcome.message
            showErrorAlert = true
        }
    }
}
