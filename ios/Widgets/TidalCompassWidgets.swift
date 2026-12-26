import WidgetKit
import SwiftUI
import ForecastKit

/// Home Screen widgets. Free users see live "now" conditions, so every timeline entry is simply that hour's "now".
/// Design reference: "Tidal Compass widget designs" mockups (project memory /widget-design.md), but with NO person
/// anywhere (William, 21 Dec 2026): the scene, when added, uses the eye view with the flat compass strip.
@main
struct TidalCompassWidgets: WidgetBundle {
    var body: some Widget { NowWidget() }
}

struct NowEntry: TimelineEntry {
    let date: Date
    let forecast: Forecast?
}

struct NowProvider: TimelineProvider {
    private var beach: String { UserDefaults(suiteName: ForecastClient.appGroup)?.string(forKey: "beach") ?? "deal" }

    func placeholder(in context: Context) -> NowEntry { NowEntry(date: Date(), forecast: nil) }

    func getSnapshot(in context: Context, completion: @escaping (NowEntry) -> Void) {
        completion(NowEntry(date: Date(), forecast: ForecastClient().cached(beach)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NowEntry>) -> Void) {
        let beach = self.beach
        Task {
            let f = try? await ForecastClient().forecast(for: beach)
            let start = Date()
            let entries = (0..<6).map { NowEntry(date: start.addingTimeInterval(Double($0) * 3600), forecast: f) }
            completion(Timeline(entries: entries, policy: .after(start.addingTimeInterval(3 * 3600))))
        }
    }
}

struct NowWidgetView: View {
    let entry: NowEntry

    var body: some View {
        // Feet and °F for US beaches, as in the app (the person's own choice lives in the app, not shared with widgets).
        let _ = (Units.imperial = entry.forecast?.imperial ?? false)
        if let f = entry.forecast {
            VStack(alignment: .leading, spacing: 3) {
                Text(f.name).font(.headline)
                if let s = f.stream(at: entry.date) {
                    line("Streams", "\(f.streamDirection(s)) · slack \(Units.clock(s.slackAt, in: f.zone))")
                }
                if let t = f.tide(at: entry.date) {
                    line("Tide", "\(t.rising ? "High" : "Low") \(Units.clock(t.next.t, in: f.zone))")
                }
                if let h = f.conditions(at: entry.date) {
                    if let k = h.windKmh, let d = h.windFromDeg { line("Wind", "\(Units.compass(d)) \(Units.knots(fromKmh: k))") }
                    if let x = h.waveMaxM { line("Swell", "<" + Units.waves(x) + (h.wavePeriodS.map { " @" + Units.seconds($0) } ?? "")) }   // same as the Swell badge: "<1.5m @6s" (< = up to, William 24 Dec)
                }
            }
            .font(.caption)
            .foregroundStyle(Theme.navy)
        } else {
            Text("3D Beach Forecast").font(.headline).foregroundStyle(Theme.navy)
        }
    }

    private func line(_ name: String, _ value: String) -> some View {
        (Text(name).bold() + Text(" " + value)).lineLimit(1).minimumScaleFactor(0.8)
    }
}

struct NowWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TidalCompassNow", provider: NowProvider()) { entry in
            NowWidgetView(entry: entry).containerBackground(Theme.tideSchoolYellow, for: .widget)
        }
        .configurationDisplayName("3D Beach Forecast")
        .description("Live tidal stream, tide, wind and swell at your beach.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
