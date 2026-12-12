import SwiftUI

struct StatsView: View {
    @Environment(\.appLanguage) private var lang
    private var stepManager = StepManager.shared

    @AppStorage(AppSettingsKey.enableDailyLimit) private var enableDailyLimit = true
    @AppStorage(AppSettingsKey.dailyStepLimit) private var dailyStepLimit = AppSettingsBounds.defaultDailyStepLimit

    @State private var analytics: StepAnalyticsSnapshot = .empty
    @State private var hasLoadedOnce = false
    @State private var isRefreshing = false
    @State private var showEraseStepsSheet = false
    @State private var showToast = false
    @State private var toastMessage = ""
    @State private var toastDismissTask: Task<Void, Never>?

    private var totalSteps: Double {
        analytics.todayStats.totalSteps
    }

    private var sources: [StepSourceStat] {
        analytics.todayStats.sources
    }

    private func isAppSource(_ sourceName: String) -> Bool {
        sourceName == Bundle.main.appName || sourceName == "GaitFit" || sourceName == "Steps+" || sourceName == "Step+"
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
        ZStack(alignment: .top) {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: AppTheme.accent)

            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lang.str(.statsTodayTitle))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                        Text(
                            Date.now.formatted(
                                Date.FormatStyle(date: .abbreviated, time: .omitted).locale(lang.locale)
                            )
                        )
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
                    .accessibilityLabel(lang.str(.refreshTodaySteps))
                    .accessibilityIdentifier("stats.refreshButton")
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 18)

                if !hasLoadedOnce && isRefreshing {
                    Spacer()
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(AppTheme.accent)
                        Text(lang.str(.loadingHealthData))
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            heroTotalCard

                            StatsActivityBarChartCard(
                                snapshot: analytics,
                                enableDailyLimit: enableDailyLimit,
                                dailyStepLimit: dailyStepLimit
                            )

                            StatsCumulativeCurveCard(
                                snapshot: analytics,
                                enableDailyLimit: enableDailyLimit,
                                dailyStepLimit: dailyStepLimit
                            )

                            dataSourcesSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .refreshable {
                        await loadStatistics()
                    }
                }
            }

            if showToast {
                FloatingToastPill(message: toastMessage)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 12)
                    .zIndex(1)
            }
        }
        .sheet(isPresented: $showEraseStepsSheet) {
            EraseAppStepsSheet(initialPreset: .today) { outcome in
                presentToast(outcome.message)
                Task { await loadStatistics() }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .task {
            await loadStatistics()
        }
    }

    private var heroTotalCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    SectionHeaderLabel(title: lang.str(.appleHealthTotal))

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(Int(totalSteps.rounded()).formatted(.number))
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(AppTheme.ink)
                            .accessibilityIdentifier("stats.totalSteps")
                        Text(lang.str(.stepsUnit))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.mutedInk)
                    }

                    if enableDailyLimit {
                        let remaining = max(0, dailyStepLimit - Int(totalSteps.rounded()))
                        Text(
                            remaining > 0
                                ? L10n.remainingBeforeLimit(remaining, language: lang)
                                : lang.str(.dailyCeilingReached)
                        )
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
                                    ? LinearGradient(
                                        colors: [AppTheme.warning, AppTheme.destructive],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : AppTheme.accentGradient,
                                style: StrokeStyle(lineWidth: 7, lineCap: .round)
                            )
                            .frame(width: 68, height: 68)
                            .rotationEffect(.degrees(-90))
                            .animation(
                                .spring(response: 0.5, dampingFraction: 0.8),
                                value: dailyProgressRatio
                            )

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
                    secondaryTint: dailyProgressRatio >= 0.95
                        ? AppTheme.destructive
                        : AppTheme.accentSecondary,
                    height: 6
                )
            }

            Divider().overlay(AppTheme.hairline)

            HStack(spacing: 10) {
                insightMetricTile(
                    icon: "figure.walk",
                    tint: AppTheme.accent,
                    label: lang.str(.estDistance),
                    value: L10n.distanceKm(analytics.todayEstimatedDistanceKm, language: lang),
                    identifier: "stats.kpi.distance"
                )
                insightMetricTile(
                    icon: "flame.fill",
                    tint: AppTheme.warning,
                    label: lang.str(.estEnergy),
                    value: L10n.caloriesKcal(analytics.todayEstimatedCalories, language: lang),
                    identifier: "stats.kpi.energy"
                )
                insightMetricTile(
                    icon: "clock.fill",
                    tint: AppTheme.accentSecondary,
                    label: lang.str(.activeHours),
                    value: L10n.activeHoursValue(analytics.activeHoursCount, language: lang),
                    identifier: "stats.kpi.activeHours"
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fancyCard(cornerRadius: 24, padding: 20)
    }

    private func insightMetricTile(
        icon: String,
        tint: Color,
        label: String,
        value: String,
        identifier: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(tint)
                Text(label)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(AppTheme.mutedInk)
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .accessibilityIdentifier(identifier)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.subtleFill)
        )
    }

    private var dataSourcesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionHeaderLabel(title: lang.str(.dataSources))
                Spacer()
                Button {
                    showEraseStepsSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(lang.str(.eraseButtonShort))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(AppTheme.destructive)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppTheme.destructive.opacity(0.11)))
                }
                .buttonStyle(ScalePressButtonStyle())
                .accessibilityIdentifier("stats.eraseStepsButton")
            }

            VStack(alignment: .leading, spacing: 18) {
                if sources.isEmpty {
                    VStack(spacing: 10) {
                        IconBadge(systemName: "figure.walk", tint: AppTheme.mutedInk, size: 46)
                        Text(lang.str(.noStepDataToday))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                            .accessibilityIdentifier("stats.emptyState")
                        Text(lang.str(.emptyStatsHint))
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
                        let sourceTint = StatsSourcePalette.color(for: source.name, appName: Bundle.main.appName)

                        VStack(spacing: 10) {
                            HStack(spacing: 10) {
                                IconBadge(
                                    systemName: iconForSource(source.name),
                                    tint: sourceTint,
                                    size: 32
                                )

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(source.name)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(AppTheme.ink)

                                        if isCurrent {
                                            Text(lang.str(.appBadge))
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(AppTheme.accent)
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(
                                                    Capsule().fill(AppTheme.accent.opacity(0.14)))
                                        }
                                    }
                                    Text(L10n.shareOfLoggedSources(sharePct, language: lang))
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
                                tint: sourceTint,
                                secondaryTint: isCurrent
                                    ? AppTheme.accentSecondary
                                    : sourceTint.opacity(0.65),
                                height: 5
                            )
                        }
                        .accessibilityIdentifier("stats.source.\(source.name)")
                    }
                }
            }
            .fancyCard(cornerRadius: 22, padding: 18)
        }
    }

    private func loadStatistics() async {
        isRefreshing = true
        analytics = await stepManager.fetchStepAnalytics()
        hasLoadedOnce = true
        isRefreshing = false
    }

    private func presentToast(_ message: String) {
        toastMessage = message
        toastDismissTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            showToast = true
        }
        toastDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.0))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                showToast = false
            }
        }
    }
}
