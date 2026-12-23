import SwiftUI
import UserNotifications
import ForecastKit

@main
struct TidalCompassApp: App {
    @State private var forecasts = ForecastStore()
    @State private var subscription = SubscriptionStore()

    init() {
        UNUserNotificationCenter.current().delegate = FloodNotificationDelegate.shared
        FloodMonitor.shared.resume()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(forecasts)
                .environment(subscription)
                .task { await subscription.start() }
        }
    }
}
