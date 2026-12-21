import SwiftUI
import ForecastKit

@main
struct TidalCompassApp: App {
    @State private var forecasts = ForecastStore()
    @State private var subscription = SubscriptionStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(forecasts)
                .environment(subscription)
                .task { await subscription.start() }
        }
    }
}
