import SwiftUI

struct FancyCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 20
    var highlightTint: Color? = nil

    func body(content: Content) -> some View {
        let strokeColors: [Color] =
            if let highlightTint {
                [highlightTint.opacity(0.55), highlightTint.opacity(0.18)]
            } else {
                [AppTheme.borderLeading, AppTheme.borderTrailing]
            }

        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.surface)
                    .shadow(
                        color: colorScheme == .dark
                            ? Color.black.opacity(0.45)
                            : Color.black.opacity(0.045),
                        radius: colorScheme == .dark ? 16 : 14,
                        x: 0,
                        y: colorScheme == .dark ? 8 : 5
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: strokeColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
    }
}

struct ScalePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

extension View {
    func fancyCard(
        cornerRadius: CGFloat = 22,
        padding: CGFloat = 20,
        highlightTint: Color? = nil
    ) -> some View {
        modifier(
            FancyCardModifier(
                cornerRadius: cornerRadius,
                padding: padding,
                highlightTint: highlightTint
            )
        )
    }
}

struct AmbientHeaderGlow: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color

    var body: some View {
        RadialGradient(
            colors: [
                tint.opacity(colorScheme == .dark ? 0.20 : 0.11),
                tint.opacity(colorScheme == .dark ? 0.06 : 0.03),
                Color.clear,
            ],
            center: .topTrailing,
            startRadius: 10,
            endRadius: 340
        )
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.45), value: tint)
    }
}

struct SectionHeaderLabel: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(1.3)
            .foregroundStyle(AppTheme.mutedInk)
    }
}

struct IconBadge: View {
    let systemName: String
    let tint: Color
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(tint.opacity(0.13))
                .frame(width: size, height: size)
            Image(systemName: systemName)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(tint)
        }
    }
}

struct ThemeToggleButton: View {
    @Environment(\.appLanguage) private var lang
    @AppStorage(AppSettingsKey.isDarkMode) private var isDarkMode = false

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                isDarkMode.toggle()
            }
        } label: {
            Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isDarkMode ? AppTheme.warning : AppTheme.ink)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 40, height: 40)
                .background(Circle().fill(AppTheme.surface))
                .overlay(Circle().strokeBorder(AppTheme.border, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(ScalePressButtonStyle())
        .accessibilityLabel(
            isDarkMode
                ? lang.t("Switch to Light Theme", zhHant: "切換為淺色主題")
                : lang.t("Switch to Dark Theme", zhHant: "切換為深色主題")
        )
        .accessibilityIdentifier("theme.toggleButton")
    }
}

struct MinimalProgressBar: View {
    let progress: Double
    let tint: Color
    var secondaryTint: Color? = nil
    var height: CGFloat = 6

    var body: some View {
        let clamped = min(1.0, max(0.0, progress))
        ZStack(alignment: .leading) {
            Capsule()
                .fill(AppTheme.subtleFill)
                .frame(height: height)
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [tint, secondaryTint ?? tint.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: height)
                .scaleEffect(x: clamped, y: 1.0, anchor: .leading)
                .animation(.spring(response: 0.45, dampingFraction: 0.82), value: clamped)
        }
    }
}

struct FloatingToastPill: View {
    let message: String
    var icon: String = "checkmark.circle.fill"
    var iconColor: Color = AppTheme.accent

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(iconColor)
                .font(.system(size: 17, weight: .semibold))
            Text(message)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.ink)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 8)
        )
        .overlay(
            Capsule()
                .strokeBorder(AppTheme.borderLeading, lineWidth: 1)
        )
        .accessibilityIdentifier("floating.toast")
    }
}

struct CleanStepperRow: View {
    let title: String
    let valueText: String
    let accentColor: Color
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int
    var identifierPrefix: String = "stepper"

    private var sliderBinding: Binding<Double> {
        Binding(
            get: { Double(value) },
            set: { newValue in
                let snapped = Int((newValue / Double(step)).rounded()) * step
                value = min(range.upperBound, max(range.lowerBound, snapped))
            }
        )
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.ink)
                    Text(valueText)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(accentColor)
                        .accessibilityIdentifier("\(identifierPrefix).value")
                }

                Spacer()

                HStack(spacing: 0) {
                    Button {
                        value = max(range.lowerBound, value - step)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 44, height: 40)
                            .contentShape(Rectangle())
                            .foregroundStyle(
                                value > range.lowerBound
                                    ? AppTheme.ink
                                    : AppTheme.mutedInk.opacity(0.35)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(value <= range.lowerBound)
                    .accessibilityLabel("Decrease \(title)")
                    .accessibilityIdentifier("\(identifierPrefix).decrement")

                    Rectangle()
                        .fill(AppTheme.hairline)
                        .frame(width: 1, height: 20)

                    Button {
                        value = min(range.upperBound, value + step)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 44, height: 40)
                            .contentShape(Rectangle())
                            .foregroundStyle(
                                value < range.upperBound
                                    ? AppTheme.ink
                                    : AppTheme.mutedInk.opacity(0.35)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(value >= range.upperBound)
                    .accessibilityLabel("Increase \(title)")
                    .accessibilityIdentifier("\(identifierPrefix).increment")
                }
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.subtleFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                )
            }

            Slider(
                value: sliderBinding,
                in: Double(range.lowerBound)...Double(range.upperBound),
                step: Double(step)
            )
            .tint(accentColor)
            .accessibilityLabel(title)
            .accessibilityValue(valueText)
        }
    }
}

struct CustomStepCapSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang

    let navigationTitle: String
    let headerLabel: String
    let currentLimit: Int
    let allowedRange: ClosedRange<Int>
    let quickOptions: [Int]
    let saveButtonTitle: String
    let identifierPrefix: String
    let onSave: (Int) -> Void

    @State private var inputText: String
    @FocusState private var isFieldFocused: Bool

    init(
        navigationTitle: String,
        headerLabel: String,
        currentLimit: Int,
        allowedRange: ClosedRange<Int>,
        quickOptions: [Int] = [10_000, 25_000, 50_000, 100_000, 250_000],
        saveButtonTitle: String,
        identifierPrefix: String,
        onSave: @escaping (Int) -> Void
    ) {
        self.navigationTitle = navigationTitle
        self.headerLabel = headerLabel
        self.currentLimit = currentLimit
        self.allowedRange = allowedRange
        self.quickOptions = quickOptions
        self.saveButtonTitle = saveButtonTitle
        self.identifierPrefix = identifierPrefix
        self.onSave = onSave
        _inputText = State(initialValue: String(currentLimit))
    }

    private var parsedLimit: Int? {
        AppSettingsBounds.parseCustomLimit(inputText, range: allowedRange)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.canvas.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(headerLabel.uppercased())
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(AppTheme.mutedInk)

                            HStack(spacing: 8) {
                                TextField(String(currentLimit), text: $inputText)
                                    .keyboardType(.numberPad)
                                    .focused($isFieldFocused)
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.ink)
                                    .accessibilityIdentifier("\(identifierPrefix).customField")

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
                                    "Valid range: \(allowedRange.lowerBound.formatted(.number)) – \(allowedRange.upperBound.formatted(.number)) steps (values outside are clamped).",
                                    zhHant:
                                        "有效範圍：\(allowedRange.lowerBound.formatted(.number)) – \(allowedRange.upperBound.formatted(.number)) 步（超出範圍將自動調整）。"
                                )
                            )
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.mutedInk)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickOptions, id: \.self) { option in
                                    let isSelected = parsedLimit == option
                                    Button {
                                        inputText = String(option)
                                    } label: {
                                        Text("\(option / 1_000)k")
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

                        Button {
                            guard let value = parsedLimit else { return }
                            onSave(value)
                            dismiss()
                        } label: {
                            Text(saveButtonTitle)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(parsedLimit != nil ? Color.white : AppTheme.mutedInk)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(
                                            parsedLimit != nil
                                                ? AnyShapeStyle(AppTheme.accentGradient)
                                                : AnyShapeStyle(AppTheme.subtleFill)
                                        )
                                )
                        }
                        .buttonStyle(ScalePressButtonStyle())
                        .disabled(parsedLimit == nil)
                        .accessibilityIdentifier("\(identifierPrefix).saveButton")
                    }
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(navigationTitle)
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
}
