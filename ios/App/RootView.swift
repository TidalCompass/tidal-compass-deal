import SwiftUI

/// Footer tabs (William, 23 Dec 2026): Kit Store bottom left, 3D Forecast in the centre, Coach Finder bottom right.
/// Navy footer with light blue icons. The TestFlight beta is 3D Forecast only, so the other tabs stay hidden until launch
/// (20 March 2027), when Coach Finder and Kit Store ship. SeaScan, when it's ready, goes right of centre.
struct RootView: View {
    /// On since 24 Dec 2026: the first build (on William's iPhone by 20 Jan) is the full app for the 1 March 2027 launch,
    /// with Coach Finder and Kit Store, as the web app has had them live since 24 Dec.
    // Off for the first App Store version (William, 26 Dec 2026: 3D Forecast only, UK, Ireland, Channel Islands).
    // Coach Finder and Kit Store stay built; turn this on in the update that adds them.
    static let showLaunchTabs = false

    @State private var tab = Tab.forecast
    enum Tab { case kit, forecast, coach }

    var body: some View {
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

