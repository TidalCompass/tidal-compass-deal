import Foundation
import Observation
import WidgetKit
import ForecastKit

/// Loads the chosen beach's forecast from the data server and tells the widgets when there is a new one.
@MainActor
@Observable
final class ForecastStore {
    var beach = UserDefaults(suiteName: ForecastClient.appGroup)?.string(forKey: "beach") ?? "deal" {
        didSet { UserDefaults(suiteName: ForecastClient.appGroup)?.set(beach, forKey: "beach") }
    }
    /// Setting it also picks feet/°F for US beaches (Units.imperial), unless the person chose otherwise in Data & safety.
    private(set) var forecast: Forecast? { didSet { Self.applyUnits(forecast) } }

    static func applyUnits(_ f: Forecast?) {
        switch UserDefaults.standard.string(forKey: "tc-units") {
        case "metric": Units.imperial = false
        case "imperial": Units.imperial = true
        default: Units.imperial = f?.imperial ?? false
        }
    }
    private(set) var error: String?
    private(set) var loading = false
    private let client = ForecastClient()

    init() { forecast = client.cached(beach); Self.applyUnits(forecast) }

    /// Switch beach (picker, or the nearest one when the app opens) and load it.
    func select(_ key: String) async {
        guard key != beach else { return }
        beach = key
        forecast = client.cached(key)
        // Always: refresh() only tells the widgets about newer data, so going back to a saved beach left them on the last one.
        WidgetCenter.shared.reloadAllTimelines()
        await refresh()
    }

    func refresh() async {
        await Countries.refresh()
        loading = true
        defer { loading = false }
        do {
            let new = try await client.fetch(beach)
            if new.generatedAt != forecast?.generatedAt { WidgetCenter.shared.reloadAllTimelines() }
            forecast = new
            error = nil
        } catch {
            // No signal: keep the saved copy if there is one, and say so (beta check, 27 Dec 2026).
            if forecast == nil { forecast = client.cached(beach) }
            if let f = forecast {
                var style = Date.FormatStyle.dateTime.weekday(.abbreviated).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
                style.timeZone = f.zone   // the beach's clock, not the phone's (a Kent phone can be on French time)
                let at = f.generatedAt.formatted(style)
                self.error = "No signal: showing the forecast saved \(at)."
            } else {
                self.error = "Couldn't reach the forecast for this beach. Check your signal, then pull down to try again, or choose another beach."
            }
        }
    }
}
