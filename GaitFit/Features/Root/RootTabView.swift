import SwiftUI

struct RootTabView: View {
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

            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.fill") }
                .tag(2)

            ConfigsView()
                .tabItem { Label("Configs", systemImage: "slider.horizontal.3") }
                .tag(3)
        }
        .tint(AppTheme.accent)
        .task {
            autoWalk.restoreSessionIfNeeded()
        }
    }
}
