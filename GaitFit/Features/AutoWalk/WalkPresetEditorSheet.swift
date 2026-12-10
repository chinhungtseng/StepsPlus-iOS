import SwiftUI

struct WalkPresetEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let editingPreset: WalkPreset?
    let onSave:
        (_ name: String, _ icon: String, _ minutesText: String, _ paceText: String) -> Result<
            WalkPreset, WalkPresetValidationError
        >

    @State private var titleText: String
    @State private var selectedIcon: String
    @State private var minutesText: String
    @State private var paceText: String
    @State private var validationError: String?
    @FocusState private var focusedField: Field?

    private enum Field {
        case title
        case minutes
        case pace
    }

    init(
        editingPreset: WalkPreset? = nil,
        defaultMinutes: String = "30",
        defaultPace: String = "100",
        onSave:
            @escaping (_ name: String, _ icon: String, _ minutesText: String, _ paceText: String) -> Result<
                WalkPreset, WalkPresetValidationError
            >
    ) {
        self.editingPreset = editingPreset
        self.onSave = onSave
        _titleText = State(initialValue: editingPreset?.name ?? "")
        _selectedIcon = State(initialValue: editingPreset?.icon ?? "figure.walk")
        _minutesText = State(initialValue: editingPreset?.minutesString ?? defaultMinutes)
        _paceText = State(initialValue: editingPreset?.paceString ?? defaultPace)
    }

    private var previewSteps: Int {
        StepInputValidator.projectedWalkSteps(minutesText: minutesText, paceText: paceText)
    }

    private var canSubmit: Bool {
        !titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && previewSteps > 0
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.canvas.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Title input
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeaderLabel(title: "Preset Title")

                            TextField("e.g. Evening Walk", text: $titleText)
                                .focused($focusedField, equals: .title)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(AppTheme.ink)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(AppTheme.surface)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(AppTheme.border, lineWidth: 1)
                                )
                                .accessibilityIdentifier("autowalk.presetEditor.titleField")
                        }

                        // Icon selector
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeaderLabel(title: "Icon")

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(WalkPresetIconCatalog.allowedIcons, id: \.self) { symbol in
                                        let isSelected = selectedIcon == symbol
                                        Button {
                                            selectedIcon = symbol
                                        } label: {
                                            Image(systemName: symbol)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(
                                                    isSelected ? AppTheme.ctaForeground : AppTheme.ink
                                                )
                                                .frame(width: 44, height: 44)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                        .fill(
                                                            isSelected
                                                                ? AppTheme.ctaBackground : AppTheme.surface
                                                        )
                                                )
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                        .strokeBorder(
                                                            isSelected ? Color.clear : AppTheme.border,
                                                            lineWidth: 1
                                                        )
                                                )
                                        }
                                        .buttonStyle(ScalePressButtonStyle())
                                        .accessibilityLabel("Icon \(symbol)")
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }

                        // Duration & Pace inputs
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeaderLabel(title: "Walk Parameters")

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
                                        TextField("30", text: $minutesText)
                                            .keyboardType(.numberPad)
                                            .focused($focusedField, equals: .minutes)
                                            .multilineTextAlignment(.trailing)
                                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                                            .monospacedDigit()
                                            .frame(width: 68)
                                            .accessibilityIdentifier("autowalk.presetEditor.durationField")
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
                                        IconBadge(
                                            systemName: "speedometer",
                                            tint: AppTheme.accentSecondary,
                                            size: 30
                                        )
                                        Text("Pace")
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundStyle(AppTheme.ink)
                                    }
                                    Spacer()
                                    HStack(spacing: 6) {
                                        TextField("100", text: $paceText)
                                            .keyboardType(.numberPad)
                                            .focused($focusedField, equals: .pace)
                                            .multilineTextAlignment(.trailing)
                                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                                            .monospacedDigit()
                                            .frame(width: 68)
                                            .accessibilityIdentifier("autowalk.presetEditor.paceField")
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
                                    Text("\(previewSteps.formatted(.number)) steps")
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(previewSteps > 0 ? AppTheme.accent : AppTheme.mutedInk)
                                }
                                .padding(.top, 10)
                                .padding(.bottom, 2)
                            }
                            .fancyCard(cornerRadius: 18, padding: 14)
                        }

                        if let validationError {
                            Text(validationError)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(AppTheme.destructive)
                                .accessibilityIdentifier("autowalk.presetEditor.error")
                        }
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    submit()
                } label: {
                    Text(editingPreset == nil ? "Add Preset" : "Save Changes")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(canSubmit ? Color.white : AppTheme.mutedInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(
                                    canSubmit
                                        ? AnyShapeStyle(AppTheme.accentGradient)
                                        : AnyShapeStyle(AppTheme.subtleFill)
                                )
                        )
                }
                .buttonStyle(ScalePressButtonStyle())
                .disabled(!canSubmit)
                .accessibilityIdentifier("autowalk.presetEditor.saveButton")
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 14)
                .background(AppTheme.canvas.opacity(0.95))
            }
            .navigationTitle(editingPreset == nil ? "New Preset" : "Edit Preset")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                if editingPreset == nil {
                    focusedField = .title
                }
            }
        }
    }

    private func submit() {
        focusedField = nil
        switch onSave(titleText, selectedIcon, minutesText, paceText) {
        case .success:
            validationError = nil
            dismiss()
        case .failure(let error):
            validationError = error.localizedDescription
        }
    }
}
