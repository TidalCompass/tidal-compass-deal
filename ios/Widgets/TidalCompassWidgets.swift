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
    /// Large widget: the top-right place, and the time its ‹ › arrows moved to (nil = now).
    var second: Forecast? = nil
    var stepped: Date? = nil
}

struct NowProvider: TimelineProvider {
    private var beach: String { UserDefaults(suiteName: ForecastClient.appGroup)?.string(forKey: "beach") ?? "deal" }

    func placeholder(in context: Context) -> NowEntry { NowEntry(date: Date(), forecast: nil) }

    func getSnapshot(in context: Context, completion: @escaping (NowEntry) -> Void) {
        let c = ForecastClient()
        completion(NowEntry(date: Date(), forecast: c.cached(beach), second: WidgetStep.second(after: beach).flatMap(c.cached)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NowEntry>) -> Void) {
        let beach = self.beach
        Task {
            let c = ForecastClient()
            let f = (try? await c.forecast(for: beach)) ?? c.cached(beach)
            var second: Forecast? = nil
            if let b2 = WidgetStep.second(after: beach) { second = (try? await c.forecast(for: b2)) ?? c.cached(b2) }
            let start = Date()
            if let shown = WidgetStep.shown, let set = WidgetStep.setAt {
                // Moved with ‹ ›: show that time, then back to now 15 minutes after the last tap.
                let back = set.addingTimeInterval(WidgetStep.keepFor)
                completion(Timeline(entries: [NowEntry(date: start, forecast: f, second: second, stepped: shown),
                                              NowEntry(date: back, forecast: f, second: second)], policy: .after(back.addingTimeInterval(3600))))
                return
            }
            let entries = (0..<6).map { NowEntry(date: start.addingTimeInterval(Double($0) * 3600), forecast: f, second: second) }
            completion(Timeline(entries: entries, policy: .after(start.addingTimeInterval(3 * 3600))))
        }
    }
}

struct NowWidgetView: View {
    let entry: NowEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        // Feet and °F for US beaches, as in the app (the person's own choice lives in the app, not shared with widgets).
        let _ = (Units.imperial = entry.forecast?.imperial ?? false)
        if let f = entry.forecast {
            if family == .systemLarge {
                LargeWidgetView(f: f, second: entry.second, shown: entry.stepped ?? entry.date, atNow: entry.stepped == nil)
            } else if family == .systemMedium {
                // Medium (mockup, William 21 Dec 2026): info column on the left, the eye-view scene on the right.
                HStack(spacing: 10) {
                    mediumInfo(f).frame(maxWidth: .infinity, alignment: .leading)
                    MiniScene(f: f, at: entry.date).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                info(f, wind: true)
            }
        } else {
            Text("3D Beach Forecast").font(.headline).foregroundStyle(Theme.navy)
        }
    }

    /// Name, then one line per element. In the medium widget Wind and Swell are badges in the scene instead.
    private func info(_ f: Forecast, wind: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(f.name).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
            if let s = f.stream(at: entry.date) {
                line("Streams", "\(f.streamDirection(s)) · slack \(Units.clock(s.slackAt, in: f.zone))")
            }
            if let t = f.tide(at: entry.date) {
                line("Tide", "\(t.rising ? "High" : "Low") \(Units.clock(t.next.t, in: f.zone))")
            }
            if wind, let h = f.conditions(at: entry.date) {
                if let k = h.windKmh, let d = h.windFromDeg { line("Wind", "\(Units.compass(d)) \(Units.knots(fromKmh: k))") }
                if let x = h.waveMaxM { line("Swell", "<" + Units.waves(x) + (h.wavePeriodS.map { " @" + Units.seconds($0) } ?? "")) }   // same as the Swell badge: "<5ft @6s" (< = up to, William 24 Dec)
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.navy)
    }

    /// Medium: the scene already shows Streams, Wind, Swell and Tide, so the column holds what it doesn't:
    /// air temperature, water temperature (the day's lowest, William's rule) and the next slack, marked as approximate.
    private func mediumInfo(_ f: Forecast) -> some View {
        let h = f.conditions(at: entry.date)
        return VStack(alignment: .leading, spacing: 3) {
            Text(f.name).font(.headline).lineLimit(2).minimumScaleFactor(0.8)   // long names (East Wittering and Bracklesham Bay) on two lines
            if let a = h?.airC { line("Air", Units.celsius(a)) }
            if let w = f.coldestWater(on: entry.date) { line("Water", Units.celsius(w)) }
            if let s = f.stream(at: entry.date) { line("Slack", "about " + Units.clock(s.slackAt, in: f.zone)) }
        }
        .font(.caption)
        .foregroundStyle(Theme.navy)
    }

    private func line(_ name: String, _ value: String) -> some View {
        (Text(name).bold() + Text(" " + value)).lineLimit(1).minimumScaleFactor(0.6)   // small widget on small phones (SE)
    }
}

/// The scene in small: sea from the beach, a light blue Streams strip along the top, the round Wind and Swell badges,
/// and a white Tide strip along the bottom, as in the app's eye view (no person, William 21 Dec 2026).
struct MiniScene: View {
    let f: Forecast
    let at: Date

    var body: some View {
        let h = f.conditions(at: at)
        VStack(spacing: 0) {
            strip(streamsText, fill: Theme.stream)
            Spacer(minLength: 0)
            // 14pt apart so the Swell arrowhead never touches the Wind badge (first Simulator run, 27 Dec).
            HStack(spacing: 14) {
                ElementBadge(name: "Wind", lines: windLines(h), fill: Theme.wind, rim: Theme.navy, ink: Theme.navy,
                             travelling: h?.windKmh != nil ? h?.windFromDeg : nil, facing: f.facesDeg,
                             radius: 21, fontSize: 9, dotted: false)
                ElementBadge(name: "Swell", lines: swellLines(h), fill: Theme.swell, rim: .white, ink: .white,
                             travelling: h?.waveMaxM != nil ? h?.waveFromDeg : nil, facing: f.facesDeg,
                             radius: 21, fontSize: 9, dotted: false)
            }
            Spacer(minLength: 0)
            strip(tideText, fill: Theme.tide)
        }
        .background(LinearGradient(colors: [Color(red: 0.05, green: 0.33, blue: 0.55), Color(red: 0.25, green: 0.68, blue: 0.78)],
                                   startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func strip(_ text: String, fill: Color) -> some View {
        Text(text).font(.system(size: 10, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(Theme.navy).frame(maxWidth: .infinity).padding(.vertical, 3).background(fill)
    }

    private var streamsText: String {
        // Same words as the scene's Streams strip (app.js streamStrip).
        if f.streamsUnsure == true { return "Streams times not confirmed here yet" }   // first: these beaches have a noStreams note too
        if f.noStreams != nil { return "Streams almost none at this beach" }
        guard let s = f.stream(at: at) else { return "Streams" }
        return "Streams \(f.streamDirection(s))"
    }

    private var tideText: String {
        guard let t = f.tide(at: at) else { return "Tide" }
        return "Tide \(t.rising ? "rising" : "falling") · \(t.rising ? "High" : "Low") \(Units.clock(t.next.t, in: f.zone))"
    }

    private func windLines(_ h: HourlyConditions?) -> [String] {
        guard let k = h?.windKmh else { return ["–"] }
        let a = Units.knotsValue(fromKmh: k), g = h?.gustKmh.map { Units.knotsValue(fromKmh: $0) }
        return [g.map { $0 > a ? "\(a)-\($0)" : "\(a)" } ?? "\(a)", "kn"]
    }

    private func swellLines(_ h: HourlyConditions?) -> [String] {
        guard let x = h?.waveMaxM else { return ["–"] }
        return ["<" + Units.waves(x)] + (h?.wavePeriodS.map { ["@" + Units.seconds($0)] } ?? [])
    }
}

struct NowWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TidalCompassNow", provider: NowProvider()) { entry in
            NowWidgetView(entry: entry).containerBackground(Theme.tideSchoolYellow, for: .widget)
        }
        .configurationDisplayName("3D Beach Forecast")
        .description("Live tidal stream, tide, wind and swell at your beach.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
