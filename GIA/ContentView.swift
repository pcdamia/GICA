import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: DataStore
    @State private var selectedTab = 0
    @State private var showSettings = false

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(showSettings: $showSettings, selectedTab: $selectedTab)
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(0)

            InvestmentPlansView(showSettings: $showSettings)
                .tabItem { Label("Plans", systemImage: "list.bullet.clipboard.fill") }
                .tag(1)

            ActivityListView()
                .tabItem { Label("Activity", systemImage: "list.bullet.rectangle") }
                .tag(2)

            WatchlistView()
                .tabItem { Label("Watchlist", systemImage: "bookmark") }
                .tag(3)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(DataStore.shared)
}
