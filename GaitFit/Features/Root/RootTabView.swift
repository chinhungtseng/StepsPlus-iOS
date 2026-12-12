import SwiftUI

struct RootTabView: View {
    @Environment(\.appLanguage) private var lang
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
        .task {
            autoWalk.restoreSessionIfNeeded()
        }
    }
}
