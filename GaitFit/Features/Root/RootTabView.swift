import SwiftUI

struct RootTabView: View {
    @Environment(\.appLanguage) private var lang
    private var autoWalk = AutoWalkManager.shared
    private var quickActionRouter = QuickActionRouter.shared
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
        .onAppear {
            applyPendingQuickAction()
        }
        .onChange(of: quickActionRouter.pendingAction) { _, _ in
            applyPendingQuickAction()
        }
        .task {
            autoWalk.restoreSessionIfNeeded()
        }
    }

    private func applyPendingQuickAction() {
        guard let action = quickActionRouter.consumePendingAction() else { return }
        selectedTab = action.targetTabIndex
    }
}
