import Foundation
import SwiftUI
import HealthKit
import ActivityKit

// ==========================================
// DESIGN SYSTEM: Pure White & Obsidian Glass
// ==========================================
private enum AppTheme {
    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    static let canvas = dynamic(
        light: UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        dark: UIColor(red: 0.043, green: 0.051, blue: 0.063, alpha: 1.0) // #0B0D10
    )

    static let surface = dynamic(
        light: UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        dark: UIColor(red: 0.082, green: 0.098, blue: 0.125, alpha: 1.0) // #151920
    )

    static let surfaceElevated = dynamic(
        light: UIColor(red: 0.985, green: 0.99, blue: 0.995, alpha: 1.0),
        dark: UIColor(red: 0.11, green: 0.133, blue: 0.168, alpha: 1.0) // #1C222B
    )

    static let subtleFill = dynamic(
        light: UIColor(red: 0.953, green: 0.961, blue: 0.973, alpha: 1.0), // #F3F5F8
        dark: UIColor(red: 0.118, green: 0.141, blue: 0.180, alpha: 1.0)  // #1E242E
    )

    static let borderLeading = dynamic(
        light: UIColor.black.withAlphaComponent(0.09),
        dark: UIColor.white.withAlphaComponent(0.16)
    )

    static let borderTrailing = dynamic(
        light: UIColor.black.withAlphaComponent(0.04),
        dark: UIColor.white.withAlphaComponent(0.04)
    )

    static let border = dynamic(
        light: UIColor.black.withAlphaComponent(0.075),
        dark: UIColor.white.withAlphaComponent(0.10)
    )

    static let hairline = dynamic(
        light: UIColor.black.withAlphaComponent(0.06),
        dark: UIColor.white.withAlphaComponent(0.08)
    )

    static let ink = Color.primary
    static let mutedInk = Color.secondary

    static let accent = dynamic(
        light: UIColor(red: 0.055, green: 0.580, blue: 0.490, alpha: 1.0), // #0E947D
        dark: UIColor(red: 0.133, green: 0.827, blue: 0.698, alpha: 1.0)   // #22D3B2
    )

    static let accentSecondary = dynamic(
        light: UIColor(red: 0.051, green: 0.498, blue: 0.620, alpha: 1.0), // #0D7F9E
        dark: UIColor(red: 0.220, green: 0.741, blue: 0.973, alpha: 1.0)   // #38BDF8
    )

    static let destructive = dynamic(
        light: UIColor(red: 0.839, green: 0.235, blue: 0.247, alpha: 1.0), // #D63C3F
        dark: UIColor(red: 1.000, green: 0.420, blue: 0.420, alpha: 1.0)   // #FF6B6B
    )

    static let warning = dynamic(
        light: UIColor(red: 0.851, green: 0.510, blue: 0.094, alpha: 1.0), // #D98218
        dark: UIColor(red: 0.984, green: 0.749, blue: 0.141, alpha: 1.0)   // #FBBF24
    )

    static let ctaBackground = dynamic(
        light: UIColor(red: 0.071, green: 0.086, blue: 0.110, alpha: 1.0),
        dark: UIColor(red: 0.965, green: 0.976, blue: 0.988, alpha: 1.0)
    )

    static let ctaForeground = dynamic(
        light: UIColor.white,
        dark: UIColor(red: 0.043, green: 0.051, blue: 0.063, alpha: 1.0)
    )

    static let accentGradient = LinearGradient(
        colors: [accent, accentSecondary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let destructiveGradient = LinearGradient(
        colors: [destructive, destructive.opacity(0.82)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// ==========================================
// REUSABLE FANCY COMPONENTS
// ==========================================
private struct FancyCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 20
    var highlightTint: Color? = nil

    func body(content: Content) -> some View {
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
                            colors: highlightTint != nil
                                ? [highlightTint!.opacity(0.55), highlightTint!.opacity(0.18)]
                                : [AppTheme.borderLeading, AppTheme.borderTrailing],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
    }
}

private struct ScalePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

private extension View {
    func fancyCard(cornerRadius: CGFloat = 22, padding: CGFloat = 20, highlightTint: Color? = nil) -> some View {
        modifier(FancyCardModifier(cornerRadius: cornerRadius, padding: padding, highlightTint: highlightTint))
    }
}

private struct AmbientHeaderGlow: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color

    var body: some View {
        RadialGradient(
            colors: [
                tint.opacity(colorScheme == .dark ? 0.20 : 0.11),
                tint.opacity(colorScheme == .dark ? 0.06 : 0.03),
                Color.clear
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

private struct SectionHeaderLabel: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(1.3)
            .foregroundStyle(AppTheme.mutedInk)
    }
}

private struct IconBadge: View {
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

private struct ThemeToggleButton: View {
    @AppStorage("isDarkMode") private var isDarkMode = false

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
        .accessibilityLabel(isDarkMode ? "Switch to Light Theme" : "Switch to Dark Theme")
    }
}

/// Zero-GeometryReader gradient progress bar to avoid extra layout passes inside lists.
private struct MinimalProgressBar: View {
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

private struct FloatingToastPill: View {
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
    }
}

private struct CleanStepperRow: View {
    let title: String
    let valueText: String
    let accentColor: Color
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int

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
                            .foregroundStyle(value > range.lowerBound ? AppTheme.ink : AppTheme.mutedInk.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                    .disabled(value <= range.lowerBound)
                    .accessibilityLabel("Decrease \(title)")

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
                            .foregroundStyle(value < range.upperBound ? AppTheme.ink : AppTheme.mutedInk.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                    .disabled(value >= range.upperBound)
                    .accessibilityLabel("Increase \(title)")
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
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(valueText)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                value = min(range.upperBound, value + step)
            case .decrement:
                value = max(range.lowerBound, value - step)
            @unknown default:
                break
            }
        }
    }
}

// ==========================================
// ROOT TAB VIEW
// ==========================================
struct ContentView: View {
    private var autoWalk = AutoWalkManager.shared
    @State private var selectedTab: Int

    init() {
        #if DEBUG
        _selectedTab = State(initialValue: UserDefaults.standard.integer(forKey: "debugInitialTab"))
        #else
        _selectedTab = State(initialValue: 0)
        #endif
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            QuickInjectView()
                .tabItem { Label("Quick", systemImage: "bolt.fill") }
                .tag(0)

            AutoWalkView()
                .tabItem { Label("Auto Walk", systemImage: "figure.walk") }
                .badge(autoWalk.isRunning ? (autoWalk.isPaused ? "II" : "●") : nil)
                .tag(1)

            StatisticView()
                .tabItem { Label("Stats", systemImage: "chart.bar.fill") }
                .tag(2)

            SettingsView()
                .tabItem { Label("Configs", systemImage: "slider.horizontal.3") }
                .tag(3)
        }
        .tint(AppTheme.accent)
        .task {
            autoWalk.restoreSessionIfNeeded()
        }
    }
}

// ==========================================
// TAB 1: Quick Inject Interface
// ==========================================
struct QuickInjectView: View {
    private var stepManager = StepManager.shared
    private let maxSteps: Double = StepManager.maxSingleInjection

    @AppStorage("enableDailyLimit") private var enableDailyLimit = true
    @AppStorage("dailyStepLimit") private var dailyStepLimit = 25000

    @State private var isAdding: Bool = true
    @State private var isProcessing: Bool = false
    @State private var customStepsString: String = ""
    @State private var showConfirmation: Bool = false
    @State private var pendingSteps: Double = 0
    @State private var showResultAlert: Bool = false
    @State private var alertMessage: String = ""
    @State private var showToast: Bool = false
    @State private var toastMessage: String = ""
    @State private var toastDismissTask: Task<Void, Never>? = nil
    @State private var tapHapticCount: Int = 0
    @State private var successHapticCount: Int = 0
    @FocusState private var isCustomFieldFocused: Bool
    @Namespace private var modeNamespace

    private let presets: [Double] = [100, 1000, 2000, 3000, 5000, 10000]
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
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
                            Text(isAdding ? "Instant Apple Health step control" : "Safely remove app-logged steps")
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
                                    Text("TODAY")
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
                                    if enableDailyLimit {
                                        Text("/ \(dailyStepLimit.formatted(.number))")
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(AppTheme.mutedInk)
                                    } else {
                                        Text("steps")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }

                            if enableDailyLimit {
                                MinimalProgressBar(
                                    progress: dailyProgressRatio,
                                    tint: dailyProgressRatio >= 0.95 ? AppTheme.warning : AppTheme.accent,
                                    secondaryTint: dailyProgressRatio >= 0.95 ? AppTheme.destructive : AppTheme.accentSecondary,
                                    height: 5
                                )
                            }
                        }
                        .fancyCard(cornerRadius: 18, padding: 14)
                    }

                    // Matched-Geometry Sliding Mode Toggle
                    HStack(spacing: 4) {
                        modeButton(title: "Add Steps", symbol: "plus", selected: isAdding, tint: AppTheme.accent) {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                isAdding = true
                            }
                        }
                        modeButton(title: "Deduct", symbol: "minus", selected: !isAdding, tint: AppTheme.destructive) {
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

                    // Quick Presets
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeaderLabel(title: "Quick Presets")

                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(presets, id: \.self) { steps in
                                Button {
                                    tapHapticCount += 1
                                    prepareForAction(steps: steps)
                                } label: {
                                    VStack(alignment: .leading, spacing: 5) {
                                        HStack {
                                            ZStack {
                                                Circle()
                                                    .fill(activeTint.opacity(0.12))
                                                    .frame(width: 24, height: 24)
                                                Image(systemName: isAdding ? "plus" : "minus")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundStyle(activeTint)
                                            }
                                            Spacer()
                                            Image(systemName: isAdding ? "arrow.up.right" : "arrow.down.right")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundStyle(AppTheme.mutedInk.opacity(0.55))
                                        }

                                        Text(Int(steps).formatted(.number))
                                            .font(.system(size: 22, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(AppTheme.ink)

                                        Text("steps")
                                            .font(.system(size: 11.5, weight: .medium))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .fancyCard(cornerRadius: 18, padding: 13)
                                    .opacity(isProcessing ? 0.55 : 1.0)
                                }
                                .buttonStyle(ScalePressButtonStyle())
                                .disabled(isProcessing)
                            }
                        }
                    }

                    // Custom Amount
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeaderLabel(title: "Custom Amount")

                        HStack(spacing: 12) {
                            HStack(spacing: 8) {
                                Text(isAdding ? "+" : "−")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(activeTint)

                                TextField("Up to \(Int(maxSteps).formatted(.number))", text: $customStepsString)
                                    .keyboardType(.numberPad)
                                    .focused($isCustomFieldFocused)
                                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .disabled(isProcessing)

                                if !customStepsString.isEmpty {
                                    Text("steps")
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
                                let sanitized = customStepsString
                                    .trimmingCharacters(in: .whitespacesAndNewlines)
                                    .replacingOccurrences(of: ",", with: "")
                                if let steps = Double(sanitized) {
                                    prepareForAction(steps: steps)
                                    customStepsString = ""
                                } else {
                                    alertMessage = "Please enter a valid number of steps."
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
                                            .foregroundStyle(customStepsString.isEmpty ? AppTheme.mutedInk : Color.white)
                                    }
                                }
                                .frame(width: 50, height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(
                                            (customStepsString.isEmpty && !isProcessing)
                                                ? AnyShapeStyle(AppTheme.subtleFill)
                                                : (isAdding ? AnyShapeStyle(AppTheme.accentGradient) : AnyShapeStyle(AppTheme.destructiveGradient))
                                        )
                                )
                                .shadow(
                                    color: (customStepsString.isEmpty && !isProcessing) ? .clear : activeTint.opacity(0.28),
                                    radius: 10,
                                    x: 0,
                                    y: 4
                                )
                            }
                            .buttonStyle(ScalePressButtonStyle())
                            .disabled(customStepsString.isEmpty || isProcessing)
                        }
                        .fancyCard(
                            cornerRadius: 20,
                            padding: 12,
                            highlightTint: isCustomFieldFocused ? activeTint : nil
                        )
                        .animation(.easeInOut(duration: 0.2), value: isCustomFieldFocused)
                    }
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
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isCustomFieldFocused = false }
                    .fontWeight(.semibold)
            }
        }
        .alert("Confirm Action", isPresented: $showConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button(isAdding ? "Add" : "Deduct", role: isAdding ? .none : .destructive) { executeAction() }
        } message: {
            Text("Are you sure you want to \(isAdding ? "add" : "deduct") \(Int(pendingSteps).formatted(.number)) steps?")
        }
        .alert("Notice", isPresented: $showResultAlert) {
            Button("OK", role: .cancel) { }
        } message: { Text(alertMessage) }
    }

    private func modeButton(
        title: String,
        symbol: String,
        selected: Bool,
        tint: Color,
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
    }

    private func prepareForAction(steps: Double) {
        var finalSteps = steps.rounded()
        if finalSteps <= 0 {
            alertMessage = "Steps must be greater than 0."
            showResultAlert = true
            return
        }
        if finalSteps > maxSteps { finalSteps = maxSteps }
        pendingSteps = finalSteps
        showConfirmation = true
    }

    private func executeAction() {
        guard !isProcessing else { return }
        isProcessing = true

        let completion: (Bool, String?, String?) -> Void = { success, message, warning in
            DispatchQueue.main.async {
                isProcessing = false
                if success {
                    if let warningText = warning {
                        alertMessage = warningText
                        showResultAlert = true
                    } else {
                        toastMessage = message ?? "Success!"
                        successHapticCount += 1
                        toastDismissTask?.cancel()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showToast = true }
                        toastDismissTask = Task { @MainActor in
                            try? await Task.sleep(for: .seconds(2.5))
                            guard !Task.isCancelled else { return }
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { showToast = false }
                        }
                    }
                } else {
                    alertMessage = message ?? "An unknown error occurred."
                    showResultAlert = true
                }
            }
        }

        if isAdding {
            stepManager.injectSafely(steps: pendingSteps, completion: completion)
        } else {
            stepManager.deduct(stepsToRemove: pendingSteps) { success, message in
                completion(success, message, nil)
            }
        }
    }
}

// ==========================================
// TAB 2: Auto Walk Interface
// ==========================================

/// Precision chronograph dial isolated to its own subview so 1 Hz updates only redraw this card.
private struct AutoWalkDialCard: View {
    @Environment(\.colorScheme) private var colorScheme
    var manager: AutoWalkManager
    @State private var pulseActive = false

    private var statusColor: Color {
        if !manager.isRunning { return AppTheme.mutedInk }
        return manager.isPaused ? AppTheme.warning : AppTheme.accent
    }

    private var statusText: String {
        if !manager.isRunning { return "Ready" }
        return manager.isPaused ? "Paused" : "Walking"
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
        return "Ends \(finish.formatted(date: .omitted, time: .shortened))"
    }

    var body: some View {
        let dialSize: CGFloat = 188
        let radius = dialSize / 2

        VStack(spacing: 10) {
            ZStack {
                // Soft luminous halo behind dial when active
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

                // Precision 48-tick outer ring
                ForEach(0..<48, id: \.self) { index in
                    let isMajor = index % 4 == 0
                    Capsule()
                        .fill(AppTheme.mutedInk.opacity(isMajor ? 0.24 : 0.10))
                        .frame(width: isMajor ? 1.5 : 1, height: isMajor ? 6 : 3.5)
                        .offset(y: -(radius + 11))
                        .rotationEffect(.degrees(Double(index) * 7.5))
                }

                // Track ring
                Circle()
                    .stroke(AppTheme.subtleFill, lineWidth: 8)
                    .frame(width: dialSize, height: dialSize)

                // Active gradient progress arc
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

                // Luminous tip orb riding the leading edge of the progress arc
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

                // Center telemetry
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        ZStack {
                            if manager.isRunning && !manager.isPaused {
                                Circle()
                                    .fill(statusColor.opacity(0.35))
                                    .frame(width: 12, height: 12)
                                    .scaleEffect(pulseActive ? 1.35 : 0.7)
                                    .opacity(pulseActive ? 0.0 : 0.8)
                                    .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false), value: pulseActive)
                            }
                            Circle()
                                .fill(statusColor)
                                .frame(width: 6, height: 6)
                        }
                        Text(statusText.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(statusColor)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(statusColor.opacity(0.11)))

                    Text(manager.formattedTime(manager.displaySeconds))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(AppTheme.ink)

                    if manager.isRunning {
                        Text("+\(Int(manager.totalStepsInjected.rounded()).formatted(.number)) steps")
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(AppTheme.accent)
                    } else {
                        Text("\(manager.projectedTotalSteps.formatted(.number)) target steps")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.mutedInk)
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

struct AutoWalkView: View {
    @Bindable private var manager = AutoWalkManager.shared

    @State private var showStopConfirmation: Bool = false
    @State private var showToast: Bool = false
    @State private var toastMessage: String = ""
    @State private var toastDismissTask: Task<Void, Never>? = nil
    @State private var tapHapticCount: Int = 0
    @FocusState private var focusedField: ConfigField?

    private enum ConfigField {
        case minutes, rate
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
        WalkPreset(name: "Pikmin", icon: "leaf.fill", minutes: "60", rate: "110")
    ]

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: ambientTint)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Header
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

                    // Isolated 1 Hz Chronograph Dial Card
                    AutoWalkDialCard(manager: manager)

                    // Fancy Presets Strip
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Presets")

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(quickPresets, id: \.name) { preset in
                                    let isSelected = (manager.minutesString == preset.minutes && manager.stepsPerMinuteString == preset.rate)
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
                                                .foregroundStyle(isSelected ? AppTheme.ctaForeground : AppTheme.accent)
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(preset.name)
                                                    .font(.system(size: 13.5, weight: .bold))
                                                    .foregroundStyle(isSelected ? AppTheme.ctaForeground : AppTheme.ink)
                                                Text("\(preset.minutes)m · \(preset.rate) spm")
                                                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                                                    .foregroundStyle(isSelected ? AppTheme.ctaForeground.opacity(0.75) : AppTheme.mutedInk)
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
                                                .strokeBorder(isSelected ? Color.clear : AppTheme.border, lineWidth: 1)
                                        )
                                        .opacity(manager.isRunning ? 0.45 : 1.0)
                                    }
                                    .buttonStyle(ScalePressButtonStyle())
                                    .disabled(manager.isRunning)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    // Session Parameters Card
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
                                    Text("min")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(AppTheme.mutedInk)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.subtleFill))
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
                                    Text("spm")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(AppTheme.mutedInk)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.subtleFill))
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
                                    .foregroundStyle(manager.projectedTotalSteps > 0 ? AppTheme.accent : AppTheme.mutedInk)
                            }
                            .padding(.top, 11)
                            .padding(.bottom, 2)
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Controls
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
                                .foregroundStyle(manager.projectedTotalSteps > 0 ? Color.white : AppTheme.mutedInk)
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
                                    color: manager.projectedTotalSteps > 0 ? AppTheme.accent.opacity(0.32) : .clear,
                                    radius: 14,
                                    x: 0,
                                    y: 6
                                )
                            }
                            .buttonStyle(ScalePressButtonStyle())
                            .disabled(manager.projectedTotalSteps <= 0)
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
                                        .strokeBorder(manager.isPaused ? Color.clear : AppTheme.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(ScalePressButtonStyle())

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
            Button("Keep Walking", role: .cancel) { }
            Button("Stop Walk", role: .destructive) {
                let saved = manager.stopWalk()
                let summary = saved > 0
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
            Button("OK", role: .cancel) { }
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

// ==========================================
// TAB 3: Statistic Interface
// ==========================================
struct StatisticView: View {
    private var stepManager = StepManager.shared

    @AppStorage("enableDailyLimit") private var enableDailyLimit = true
    @AppStorage("dailyStepLimit") private var dailyStepLimit = 25000

    @State private var totalSteps: Double = 0
    @State private var sources: [StepSourceStat] = []
    @State private var hasLoadedOnce: Bool = false
    @State private var isRefreshing: Bool = false

    private func isAppSource(_ sourceName: String) -> Bool {
        sourceName == Bundle.main.appName || sourceName == "Steps+" || sourceName == "Step+"
    }

    private func iconForSource(_ sourceName: String) -> String {
        if isAppSource(sourceName) { return "figure.walk" }
        let lower = sourceName.lowercased()
        if lower.contains("watch") { return "applewatch" }
        if lower.contains("iphone") { return "iphone" }
        return "heart.fill"
    }

    private var dailyProgressRatio: Double {
        guard dailyStepLimit > 0 else { return 0 }
        return min(1.0, max(0.0, totalSteps / Double(dailyStepLimit)))
    }

    private var totalSourceSum: Double {
        max(1.0, sources.reduce(0) { $0 + $1.steps })
    }

    private var maxSourceSteps: Double {
        max(1.0, sources.first?.steps ?? totalSteps)
    }

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: AppTheme.accent)

            VStack(spacing: 0) {
                // Header
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Today")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                        Text(Date.now.formatted(date: .abbreviated, time: .omitted))
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.mutedInk)
                    }

                    Spacer()

                    ThemeToggleButton()

                    Button {
                        Task { await loadStatistics() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                            .rotationEffect(.degrees(isRefreshing ? 360 : 0))
                            .animation(
                                isRefreshing
                                    ? .linear(duration: 0.8).repeatForever(autoreverses: false)
                                    : .default,
                                value: isRefreshing
                            )
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(AppTheme.surface))
                            .overlay(Circle().strokeBorder(AppTheme.border, lineWidth: 1))
                            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
                    }
                    .buttonStyle(ScalePressButtonStyle())
                    .disabled(isRefreshing)
                    .accessibilityLabel("Refresh Today's Steps")
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 18)

                if !hasLoadedOnce && isRefreshing {
                    Spacer()
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(AppTheme.accent)
                        Text("Loading HealthKit data…")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            // Hero Total Card with Mini Progress Ring
                            VStack(alignment: .leading, spacing: 16) {
                                HStack(alignment: .center, spacing: 16) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        SectionHeaderLabel(title: "Apple Health Total")

                                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                                            Text(Int(totalSteps.rounded()).formatted(.number))
                                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                                .monospacedDigit()
                                                .contentTransition(.numericText())
                                                .foregroundStyle(AppTheme.ink)
                                            Text("steps")
                                                .font(.system(size: 15, weight: .medium))
                                                .foregroundStyle(AppTheme.mutedInk)
                                        }

                                        if enableDailyLimit {
                                            let remaining = max(0, dailyStepLimit - Int(totalSteps.rounded()))
                                            Text(remaining > 0 ? "\(remaining.formatted(.number)) remaining before limit" : "Daily ceiling reached")
                                                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                                .foregroundStyle(remaining > 0 ? AppTheme.mutedInk : AppTheme.warning)
                                        }
                                    }

                                    Spacer()

                                    if enableDailyLimit {
                                        ZStack {
                                            Circle()
                                                .stroke(AppTheme.subtleFill, lineWidth: 7)
                                                .frame(width: 68, height: 68)
                                            Circle()
                                                .trim(from: 0, to: CGFloat(dailyProgressRatio))
                                                .stroke(
                                                    dailyProgressRatio >= 0.95
                                                        ? LinearGradient(colors: [AppTheme.warning, AppTheme.destructive], startPoint: .topLeading, endPoint: .bottomTrailing)
                                                        : AppTheme.accentGradient,
                                                    style: StrokeStyle(lineWidth: 7, lineCap: .round)
                                                )
                                                .frame(width: 68, height: 68)
                                                .rotationEffect(.degrees(-90))
                                                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: dailyProgressRatio)

                                            Text("\(Int((dailyProgressRatio * 100).rounded()))%")
                                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                                .monospacedDigit()
                                                .foregroundStyle(AppTheme.ink)
                                        }
                                    }
                                }

                                if enableDailyLimit {
                                    MinimalProgressBar(
                                        progress: dailyProgressRatio,
                                        tint: dailyProgressRatio >= 0.95 ? AppTheme.warning : AppTheme.accent,
                                        secondaryTint: dailyProgressRatio >= 0.95 ? AppTheme.destructive : AppTheme.accentSecondary,
                                        height: 6
                                    )
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fancyCard(cornerRadius: 24, padding: 22)

                            // Data Sources Breakdown
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeaderLabel(title: "Data Sources")

                                VStack(alignment: .leading, spacing: 18) {
                                    if sources.isEmpty {
                                        VStack(spacing: 10) {
                                            IconBadge(systemName: "figure.walk", tint: AppTheme.mutedInk, size: 46)
                                            Text("No step data recorded today")
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(AppTheme.ink)
                                            Text("Add steps from Quick or start an Auto Walk.")
                                                .font(.system(size: 13))
                                                .foregroundStyle(AppTheme.mutedInk)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 24)
                                    } else {
                                        ForEach(sources) { source in
                                            let barRatio = min(1.0, max(0.0, source.steps / maxSourceSteps))
                                            let sharePct = Int(((source.steps / totalSourceSum) * 100).rounded())
                                            let isCurrent = isAppSource(source.name)

                                            VStack(spacing: 10) {
                                                HStack(spacing: 10) {
                                                    IconBadge(
                                                        systemName: iconForSource(source.name),
                                                        tint: isCurrent ? AppTheme.accent : AppTheme.mutedInk,
                                                        size: 32
                                                    )

                                                    VStack(alignment: .leading, spacing: 2) {
                                                        HStack(spacing: 6) {
                                                            Text(source.name)
                                                                .font(.system(size: 15, weight: .semibold))
                                                                .foregroundStyle(AppTheme.ink)

                                                            if isCurrent {
                                                                Text("App")
                                                                    .font(.system(size: 10, weight: .bold))
                                                                    .foregroundStyle(AppTheme.accent)
                                                                    .padding(.horizontal, 7)
                                                                    .padding(.vertical, 2)
                                                                    .background(Capsule().fill(AppTheme.accent.opacity(0.14)))
                                                            }
                                                        }
                                                        Text("\(sharePct)% of logged sources")
                                                            .font(.system(size: 11.5, weight: .medium))
                                                            .foregroundStyle(AppTheme.mutedInk)
                                                    }

                                                    Spacer()

                                                    Text(Int(source.steps.rounded()).formatted(.number))
                                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                                        .monospacedDigit()
                                                        .foregroundStyle(AppTheme.ink)
                                                }

                                                MinimalProgressBar(
                                                    progress: barRatio,
                                                    tint: isCurrent ? AppTheme.accent : AppTheme.ink.opacity(0.35),
                                                    secondaryTint: isCurrent ? AppTheme.accentSecondary : AppTheme.ink.opacity(0.20),
                                                    height: 5
                                                )
                                            }
                                        }
                                    }
                                }
                                .fancyCard(cornerRadius: 22, padding: 18)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .refreshable {
                        await loadStatistics()
                    }
                }
            }
        }
        .task {
            await loadStatistics()
        }
    }

    private func loadStatistics() async {
        isRefreshing = true
        let stats = await stepManager.fetchTodayStepStats()
        totalSteps = stats.totalSteps
        sources = stats.sources
        hasLoadedOnce = true
        isRefreshing = false
    }
}

// ==========================================
// TAB 4: User Configs & Settings
// ==========================================
struct SettingsView: View {
    @AppStorage("isDarkMode") private var isDarkMode = false

    @AppStorage("enableDailyLimit") private var enableDailyLimit = true
    @AppStorage("dailyStepLimit") private var dailyStepLimit = 25000

    @AppStorage("enableThresholdAlert") private var enableThresholdAlert = false
    @AppStorage("thresholdPercentage") private var thresholdPercentage = 80

    @AppStorage("humanizeData") private var humanizeData = true

    @AppStorage("enableLiveActivity") private var enableLiveActivity = true
    @AppStorage("liveActivityInterval") private var liveActivityInterval = 15

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: isDarkMode ? AppTheme.accentSecondary : AppTheme.accent)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    // Header
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Configs")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                        Text("Theme, safeguards, and Live Activity")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                    .padding(.top, 16)

                    // Appearance (Light Default / Dark Theme Switch)
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Appearance")

                        VStack(spacing: 12) {
                            Toggle(isOn: $isDarkMode.animation(.easeInOut(duration: 0.25))) {
                                HStack(spacing: 12) {
                                    IconBadge(
                                        systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill",
                                        tint: isDarkMode ? AppTheme.warning : AppTheme.accent
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Dark Theme")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(AppTheme.ink)
                                        Text(isDarkMode ? "Obsidian dark surface active" : "Pure white light theme active")
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Safety Safeguards
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Safety Safeguards")

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableDailyLimit.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "shield.checkered", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Daily Maximum")
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("Block injections above your daily cap")
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)

                            if enableDailyLimit {
                                Divider().overlay(AppTheme.hairline)

                                CleanStepperRow(
                                    title: "Daily Step Limit",
                                    valueText: "\(dailyStepLimit.formatted(.number)) steps",
                                    accentColor: AppTheme.accent,
                                    value: $dailyStepLimit,
                                    range: 5000...100000,
                                    step: 1000
                                )

                                Divider().overlay(AppTheme.hairline)

                                Toggle(isOn: $enableThresholdAlert.animation(.easeInOut(duration: 0.2))) {
                                    HStack(spacing: 12) {
                                        IconBadge(systemName: "exclamationmark.triangle.fill", tint: AppTheme.warning)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Approach Warning")
                                                .font(.system(size: 15, weight: .semibold))
                                            Text("Alert before reaching your daily limit")
                                                .font(.system(size: 12))
                                                .foregroundStyle(AppTheme.mutedInk)
                                        }
                                    }
                                }
                                .tint(AppTheme.accent)

                                if enableThresholdAlert {
                                    Divider().overlay(AppTheme.hairline)

                                    CleanStepperRow(
                                        title: "Warning Threshold",
                                        valueText: "\(thresholdPercentage)% of limit",
                                        accentColor: AppTheme.warning,
                                        value: $thresholdPercentage,
                                        range: 50...95,
                                        step: 5
                                    )
                                }
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Simulation Preferences
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Simulation")

                        VStack(spacing: 12) {
                            Toggle(isOn: $humanizeData) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "waveform.path.ecg", tint: AppTheme.accentSecondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Humanize Pace")
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("Adds ±15% natural batch variance while keeping the exact total")
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // Live Activity
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Lock Screen & Dynamic Island")

                        VStack(spacing: 16) {
                            Toggle(isOn: $enableLiveActivity.animation(.easeInOut(duration: 0.2))) {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "sparkles.rectangle.stack.fill", tint: AppTheme.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Live Activity")
                                            .font(.system(size: 15, weight: .semibold))
                                        Text("Track active Auto Walk sessions on the Lock Screen")
                                            .font(.system(size: 12))
                                            .foregroundStyle(AppTheme.mutedInk)
                                    }
                                }
                            }
                            .tint(AppTheme.accent)

                            if enableLiveActivity {
                                Divider().overlay(AppTheme.hairline)

                                CleanStepperRow(
                                    title: "Refresh Interval",
                                    valueText: "Every \(liveActivityInterval)s",
                                    accentColor: AppTheme.accent,
                                    value: $liveActivityInterval,
                                    range: 1...60,
                                    step: 1
                                )
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }

                    // About
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "About")

                        VStack(spacing: 14) {
                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "figure.walk.circle.fill", tint: AppTheme.accent, size: 30)
                                    Text("App")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                Spacer()
                                Text(Bundle.main.appName)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(AppTheme.mutedInk)
                            }

                            Divider().overlay(AppTheme.hairline)

                            HStack {
                                HStack(spacing: 10) {
                                    IconBadge(systemName: "tag.fill", tint: AppTheme.mutedInk, size: 30)
                                    Text("Version")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                Spacer()
                                Text(Bundle.main.appVersion)
                                    .font(.system(size: 15, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.mutedInk)
                            }
                        }
                        .fancyCard(cornerRadius: 20, padding: 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .sensoryFeedback(.selection, trigger: dailyStepLimit)
        .sensoryFeedback(.selection, trigger: thresholdPercentage)
        .sensoryFeedback(.selection, trigger: liveActivityInterval)
    }
}

extension Bundle {
    var appName: String {
        if let displayName = object(forInfoDictionaryKey: "CFBundleDisplayName") as? String, !displayName.isEmpty {
            return displayName
        }
        if let bundleName = object(forInfoDictionaryKey: "CFBundleName") as? String, !bundleName.isEmpty {
            return bundleName
        }
        return "App"
    }

    var appVersion: String {
        if let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String, !version.isEmpty {
            return version
        }
        return "1.0"
    }
}
