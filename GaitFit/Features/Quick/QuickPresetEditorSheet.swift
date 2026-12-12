import SwiftUI

struct QuickPresetEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang

    let editingAmount: Int?
    let maxAmount: Int
    let onSave: (_ text: String) -> Result<Int, QuickPresetValidationError>

    @State private var amountText: String
    @State private var validationError: String?
    @FocusState private var isFieldFocused: Bool

    private let suggestions = [250, 500, 1_500, 2_500, 7_500, 15_000]

    init(
        editingAmount: Int? = nil,
        maxAmount: Int = AppSettingsBounds.defaultMaxSingleInjection,
        onSave: @escaping (_ text: String) -> Result<Int, QuickPresetValidationError>
    ) {
        self.editingAmount = editingAmount
        self.maxAmount = max(1, maxAmount)
        self.onSave = onSave
        _amountText = State(initialValue: editingAmount.map(String.init) ?? "")
    }

    private var canSubmit: Bool {
        !amountText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.canvas.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeaderLabel(title: lang.t("Preset Step Count", zhHant: "預設步數"))

                            HStack(spacing: 8) {
                                TextField(lang.t("e.g. 2500", zhHant: "例如 2500"), text: $amountText)
                                    .keyboardType(.numberPad)
                                    .focused($isFieldFocused)
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.ink)
                                    .accessibilityIdentifier("quick.presetEditor.amountField")

                                Text(lang.t("steps", zhHant: "步"))
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(AppTheme.mutedInk)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(AppTheme.surface)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(AppTheme.border, lineWidth: 1)
                            )

                            Text(
                                lang.t(
                                    "Valid range: 1 – \(maxAmount.formatted(.number)) steps.",
                                    zhHant: "有效範圍：1 – \(maxAmount.formatted(.number)) 步。"
                                )
                            )
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.mutedInk)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(suggestions, id: \.self) { option in
                                    let trimmed = amountText.trimmingCharacters(in: .whitespacesAndNewlines)
                                    let isSelected = trimmed == String(option)
                                    Button {
                                        amountText = String(option)
                                        validationError = nil
                                    } label: {
                                        Text(option.formatted(.number))
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(isSelected ? AppTheme.ctaForeground : AppTheme.ink)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 7)
                                            .background(
                                                Capsule()
                                                    .fill(isSelected ? AppTheme.ctaBackground : AppTheme.surface)
                                            )
                                            .overlay(
                                                Capsule()
                                                    .strokeBorder(
                                                        isSelected ? Color.clear : AppTheme.border,
                                                        lineWidth: 1
                                                    )
                                            )
                                    }
                                    .buttonStyle(ScalePressButtonStyle())
                                }
                            }
                        }

                        if let validationError {
                            Text(validationError)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(AppTheme.destructive)
                                .accessibilityIdentifier("quick.presetEditor.error")
                        }

                        Button {
                            submit()
                        } label: {
                            Text(
                                editingAmount == nil
                                    ? lang.t("Add Preset", zhHant: "新增預設")
                                    : lang.t("Save Changes", zhHant: "儲存變更")
                            )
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
                        .accessibilityIdentifier("quick.presetEditor.saveButton")
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(
                editingAmount == nil
                    ? lang.t("New Quick Preset", zhHant: "新增快速預設")
                    : lang.t("Edit Quick Preset", zhHant: "編輯快速預設")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lang.t("Cancel", zhHant: "取消")) { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(lang.t("Done", zhHant: "完成")) { isFieldFocused = false }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                isFieldFocused = true
            }
        }
    }

    private func submit() {
        isFieldFocused = false
        switch onSave(amountText) {
        case .success:
            validationError = nil
            dismiss()
        case .failure(let error):
            validationError = error.localizedDescription
        }
    }
}
