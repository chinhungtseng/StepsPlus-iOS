import SwiftUI

struct RootTabView: View {
    @Environment(\.appLanguage) private var lang
    private var autoWalk = AutoWalkManager.shared
    private var stepManager = StepManager.shared
    private var quickActionRouter = QuickActionRouter.shared
    @State private var selectedTab: Int
    @State private var showQuickActionToast = false
    @State private var quickActionToastMessage = ""
    @State private var quickActionToastTask: Task<Void, Never>?
    @State private var quickActionSuccessHaptic = 0
    @State private var quickActionErrorHaptic = 0

    init() {
        #if DEBUG
            _selectedTab = State(initialValue: UserDefaults.standard.integer(forKey: "debugInitialTab"))
        #else
            _selectedTab = State(initialValue: 0)
        #endif
    }

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $selectedTab) {
                QuickInjectView()
                    .tabItem { Label(lang.str(.tabQuick), systemImage: "bolt.fill") }
                    .tag(0)

                AutoWalkView()
                    .tabItem { Label(lang.str(.tabAutoWalk), systemImage: "figure.walk") }
                    .badge(autoWalk.isRunning ? (autoWalk.isPaused ? "II" : "●") : nil)
                    .tag(1)

                StatsView()
                    .tabItem { Label(lang.str(.tabStats), systemImage: "chart.bar.fill") }
                    .tag(2)

                SettingsView()
                    .tabItem { Label(lang.str(.tabSettings), systemImage: "gearshape.fill") }
                    .tag(3)
            }
            .tint(AppTheme.accent)

            if showQuickActionToast {
                FloatingToastPill(message: quickActionToastMessage)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 12)
                    .zIndex(1)
                    .accessibilityIdentifier("root.quickActionToast")
            }
        }
        .sensoryFeedback(.success, trigger: quickActionSuccessHaptic)
        .sensoryFeedback(.warning, trigger: quickActionErrorHaptic)
        .onAppear {
            applyPendingQuickAction()
        }
        .onChange(of: quickActionRouter.pendingAction) { _, _ in
            applyPendingQuickAction()
        }
        .onOpenURL { url in
            quickActionRouter.handle(url: url)
        }
        .task {
            autoWalk.restoreSessionIfNeeded()
        }
    }

    private func applyPendingQuickAction() {
        guard let action = quickActionRouter.consumePendingAction() else { return }

        if let targetTab = action.targetTabIndex {
            selectedTab = targetTab
            return
        }

        if let amount = action.stepAmount {
            Task { @MainActor in
                let result = await stepManager.injectSafely(steps: Double(amount))
                if result.success {
                    quickActionSuccessHaptic += 1
                    presentQuickActionToast(result.warning ?? result.message ?? lang.str(.successFallback))
                } else {
                    quickActionErrorHaptic += 1
                    presentQuickActionToast(result.message ?? lang.str(.unknownError))
                }
            }
        }
    }

    private func presentQuickActionToast(_ message: String) {
        quickActionToastMessage = message
        quickActionToastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            showQuickActionToast = true
        }
        quickActionToastTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.0))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                showQuickActionToast = false
            }
        }
    }
}
