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
                .tabItem { Label(lang.t("Quick", zhHant: "快速"), systemImage: "bolt.fill") }
                .tag(0)

            AutoWalkView()
                .tabItem { Label(lang.t("Auto Walk", zhHant: "自動步行"), systemImage: "figure.walk") }
                .badge(autoWalk.isRunning ? (autoWalk.isPaused ? "II" : "●") : nil)
                .tag(1)

            StatsView()
                .tabItem { Label(lang.t("Stats", zhHant: "統計"), systemImage: "chart.bar.fill") }
                .tag(2)

            SettingsView()
                .tabItem { Label(lang.t("Settings", zhHant: "設定"), systemImage: "gearshape.fill") }
                .tag(3)
        }
        .tint(AppTheme.accent)
        .task {
            autoWalk.restoreSessionIfNeeded()
        }
    }
}
