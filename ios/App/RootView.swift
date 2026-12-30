import SwiftUI

/// Footer tabs (William, 23 Dec 2026): Kit Store bottom left, 3D Forecast in the centre, Coach Finder bottom right.
/// Navy footer with light blue icons. TestFlight builds 1 and 2 were 3D Forecast only; from build 3 all three tabs show.
/// SeaScan, when it's ready, goes right of centre.
struct RootView: View {
    /// On for the first public version, mid-January 2027 (William, 30 Dec 2026: "it's essential that the kit store and coach
    /// finder are both in the mobile app"). Coach Finder lists only coaches who said yes; see ios/tools/export_listings.js.
    static let showLaunchTabs = true

    @State private var tab = Tab.forecast
    enum Tab { case kit, forecast, coach }

    var body: some View {
        tabs.safeAreaInset(edge: .top, spacing: 0) { TopBanner() }   // upgrade or sponsor line, for every user
    }

    @ViewBuilder private var tabs: some View {
        if Self.showLaunchTabs {
            TabView(selection: $tab) {
                KitStoreView().tabItem { Label("Kit Store", systemImage: "bag") }.tag(Tab.kit)
                ContentView().tabItem { Label("3D Forecast", systemImage: "water.waves") }.tag(Tab.forecast)
                CoachFinderView().tabItem { Label("Coach Finder", systemImage: "graduationcap") }.tag(Tab.coach)
            }
            .tint(Theme.stream)
            .toolbarBackground(Theme.navy, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(.dark, for: .tabBar)
        } else {
            ContentView()
        }
    }
}

