import SwiftUI

/// Footer tabs (William, 23 Dec 2026): Kit Store bottom left, 3D Forecast in the centre, Coach Finder bottom right.
/// Navy footer with light blue icons. The TestFlight beta is 3D Forecast only, so the other tabs stay hidden until launch
/// (20 March 2027), when Coach Finder and Kit Store ship. SeaScan, when it's ready, goes right of centre.
struct RootView: View {
    static let showLaunchTabs = false   // turn on for the launch build

    @State private var tab = Tab.forecast
    enum Tab { case kit, forecast, coach }

    var body: some View {
        if Self.showLaunchTabs {
            TabView(selection: $tab) {
                ComingSoon(title: "Kit Store").tabItem { Label("Kit Store", systemImage: "bag") }.tag(Tab.kit)
                ContentView().tabItem { Label("3D Forecast", systemImage: "water.waves") }.tag(Tab.forecast)
                ComingSoon(title: "Coach Finder").tabItem { Label("Coach Finder", systemImage: "graduationcap") }.tag(Tab.coach)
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

/// Placeholder until the Coach Finder and Kit Store screens are ported from the web app.
private struct ComingSoon: View {
    let title: String
    var body: some View {
        Text(title).font(.title2.bold()).foregroundStyle(Theme.navy)
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.tideSchoolYellow.ignoresSafeArea())
    }
}
