import SwiftUI

struct StatsView: View {
    @Environment(\.appLanguage) private var lang
    private var stepManager = StepManager.shared

    @AppStorage(AppSettingsKey.enableDailyLimit) private var enableDailyLimit = true
    @AppStorage(AppSettingsKey.dailyStepLimit) private var dailyStepLimit = AppSettingsBounds.defaultDailyStepLimit

    @State private var totalSteps: Double = 0
    @State private var sources: [StepSourceStat] = []
    @State private var hasLoadedOnce = false
    @State private var isRefreshing = false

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
        ZStack {
            AppTheme.canvas.ignoresSafeArea()
            AmbientHeaderGlow(tint: AppTheme.accent)

            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lang.t("Today", zhHant: "今日步數"))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                        Text(
                            Date.now.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(lang.locale))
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
                    .accessibilityLabel(lang.t("Refresh Today's Steps", zhHant: "重新整理今日步數"))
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
                        Text(lang.t("Loading HealthKit data…", zhHant: "正在載入健康資料…"))
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.mutedInk)
                    }
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack(alignment: .center, spacing: 16) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        SectionHeaderLabel(title: lang.t("Apple Health Total", zhHant: "Apple 健康總計"))

                                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                                            Text(Int(totalSteps.rounded()).formatted(.number))
                                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                                .monospacedDigit()
                                                .contentTransition(.numericText())
                                                .foregroundStyle(AppTheme.ink)
                                                .accessibilityIdentifier("stats.totalSteps")
                                            Text(lang.t("steps", zhHant: "步"))
                                                .font(.system(size: 15, weight: .medium))
                                                .foregroundStyle(AppTheme.mutedInk)
                                        }

                                        if enableDailyLimit {
                                            let remaining = max(0, dailyStepLimit - Int(totalSteps.rounded()))
                                            Text(
                                                remaining > 0
                                                    ? lang.t(
                                                        "\(remaining.formatted(.number)) remaining before limit",
                                                        zhHant: "距離上限還差 \(remaining.formatted(.number)) 步"
                                                    )
                                                    : lang.t("Daily ceiling reached", zhHant: "已達每日上限")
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
                                                    value: dailyProgressRatio)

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
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fancyCard(cornerRadius: 24, padding: 22)

                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeaderLabel(title: lang.t("Data Sources", zhHant: "資料來源"))

                                VStack(alignment: .leading, spacing: 18) {
                                    if sources.isEmpty {
                                        VStack(spacing: 10) {
                                            IconBadge(systemName: "figure.walk", tint: AppTheme.mutedInk, size: 46)
                                            Text(lang.t("No step data recorded today", zhHant: "今日尚無步數紀錄"))
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(AppTheme.ink)
                                                .accessibilityIdentifier("stats.emptyState")
                                            Text(
                                                lang.t(
                                                    "Add steps from Quick or start an Auto Walk.",
                                                    zhHant: "可從「快速」新增步數，或開始「自動步行」。"
                                                )
                                            )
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
                                                                Text(lang.t("App", zhHant: "本 App"))
                                                                    .font(.system(size: 10, weight: .bold))
                                                                    .foregroundStyle(AppTheme.accent)
                                                                    .padding(.horizontal, 7)
                                                                    .padding(.vertical, 2)
                                                                    .background(
                                                                        Capsule().fill(AppTheme.accent.opacity(0.14)))
                                                            }
                                                        }
                                                        Text(
                                                            lang.t(
                                                                "\(sharePct)% of logged sources",
                                                                zhHant: "佔所有紀錄來源 \(sharePct)%"
                                                            )
                                                        )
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
                                                    secondaryTint: isCurrent
                                                        ? AppTheme.accentSecondary
                                                        : AppTheme.ink.opacity(0.20),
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
