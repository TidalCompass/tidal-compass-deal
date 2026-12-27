import WidgetKit
import SwiftUI
import AppIntents
import ForecastKit

// The large Home Screen widget, laid out exactly like William's original widget (screenshot 27 Dec 2026): two places at the
// top (weather, air temperature, tide curve, High and Low, or Swell and Wind where there is hardly any tide), the date row
// with water temperature, ‹ › and refresh, the scene, then Tidal Intensity. Kept from his later choices: no person, the flat
// compass strip, round Wind and Swell badges, wind in knots, swell in feet.

/// Where the widget's ‹ › arrows have moved it to. Goes back to now 15 minutes after the last tap.
enum WidgetStep {
    static let defaults = UserDefaults(suiteName: ForecastClient.appGroup)
    static let keepFor: TimeInterval = 15 * 60
    static var shown: Date? {
        guard let d = defaults?.object(forKey: "widgetShown") as? Date, let set = defaults?.object(forKey: "widgetShownSet") as? Date,
              Date().timeIntervalSince(set) < keepFor, d > Date() else { return nil }
        return d
    }
    static var setAt: Date? { defaults?.object(forKey: "widgetShownSet") as? Date }
    static func save(_ d: Date?) {
        defaults?.set(d, forKey: "widgetShown"); defaults?.set(d.map { _ in Date() }, forKey: "widgetShownSet")
    }
    /// The top-right place: the first favourite that isn't the widget's own beach (William stars Llançà).
    static func second(after beach: String) -> String? {
        (defaults?.stringArray(forKey: "tc-fav") ?? []).first { $0 != beach }
    }
}

/// ‹ and › on the widget: an hour back or on, within the forecast and the 5 days (same rule as the app's arrows).
struct StepIntent: AppIntent {
    static let title: LocalizedStringResource = "Step the forecast"
    @Parameter(title: "Hours") var hours: Int
    init() {}
    init(hours: Int) { self.hours = hours }

    func perform() async throws -> some IntentResult {
        let beach = WidgetStep.defaults?.string(forKey: "beach") ?? "deal"
        let now = Date(), hour = 3600.0
        let base = WidgetStep.shown ?? Date(timeIntervalSince1970: (now.timeIntervalSince1970 / hour).rounded(.down) * hour)
        var next = base.addingTimeInterval(Double(hours) * hour)
        if let last = ForecastClient().cached(beach)?.hours.last?.t { next = min(next, last) }
        let subscribed = WidgetStep.defaults?.bool(forKey: "subscribed") ?? false
        if next <= now { WidgetStep.save(nil) }
        else if Access.inRange(next), Access.canView(next, subscribed: subscribed) { WidgetStep.save(next) }
        return .result()
    }
}

/// The refresh arrow: back to now, with fresh forecasts.
struct RefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "Refresh the forecast"
    func perform() async throws -> some IntentResult {
        WidgetStep.save(nil)
        let client = ForecastClient()
        let beach = WidgetStep.defaults?.string(forKey: "beach") ?? "deal"
        _ = try? await client.forecast(for: beach)
        if let b2 = WidgetStep.second(after: beach) { _ = try? await client.forecast(for: b2) }
        return .result()
    }
}

struct LargeWidgetView: View {
    let f: Forecast
    let second: Forecast?
    let shown: Date
    let atNow: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                PlaceColumn(f: f, at: shown)
                if let s = second { PlaceColumn(f: s, at: shown) } else { PlaceColumn(f: f, at: shown, seaOnly: true) }
            }
            Spacer(minLength: 3)
            dateRow
            Spacer(minLength: 3)
            // Takes the room that's left, up to the 14 Plus size, so small phones (SE) keep their margins.
            LargeScene(f: f, at: shown).frame(minHeight: 92, maxHeight: 132).layoutPriority(-1)
            Spacer(minLength: 3)
            intensity
        }
        .foregroundStyle(Theme.navy)
    }

    private var dateRow: some View {
        HStack(spacing: 6) {
            // The time must always show, and the day too: the weekday, then the date, then the water temperature drop first.
            let clock = Units.clock(shown, in: f.zone), weekday = String(Self.day(shown, f.zone).prefix(3))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { Text(Self.day(shown, f.zone) + " · " + clock).font(.system(size: 18, weight: .bold)); water }
                HStack(spacing: 6) { Text(Self.day(shown, f.zone, weekday: false) + " · " + clock).font(.system(size: 18, weight: .bold)); water }
                HStack(spacing: 6) { Text(weekday + " " + clock).font(.system(size: 18, weight: .bold)); water }
                Text(weekday + " " + clock).font(.system(size: 18, weight: .bold))
                Text(weekday + " " + clock).font(.system(size: 15, weight: .bold))
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(intent: StepIntent(hours: -1)) { arrow("chevron.left") }.buttonStyle(.plain).disabled(atNow).opacity(atNow ? 0.35 : 1)
                .accessibilityLabel("An hour earlier")
            Button(intent: StepIntent(hours: 1)) { arrow("chevron.right") }.buttonStyle(.plain).accessibilityLabel("An hour later")
            Button(intent: RefreshIntent()) { arrow("arrow.clockwise") }.buttonStyle(.plain).accessibilityLabel("Refresh, back to now")
        }
    }

    /// The day's lowest water temperature (William's rule).
    @ViewBuilder private var water: some View {
        if let w = f.coldestWater(on: shown) {
            HStack(spacing: 3) { Image(systemName: "water.waves"); Text(Units.celsius(w)) }.font(.system(size: 16))
                .accessibilityElement(children: .ignore).accessibilityLabel("Water \(Units.celsius(w))")
        }
    }

    private func arrow(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 18, weight: .medium)).frame(width: 30, height: 30).contentShape(Rectangle())
    }

    private var intensity: some View {
        let cf = f.coefficient(on: shown), x = cf.map { max(0, min(1, (Double($0) - 20) / 100)) } ?? 0
        return HStack(spacing: 10) {
            Text(Readings.dayWord(shown, f) + " Tidal Intensity").font(.system(size: 17, weight: .semibold)).lineLimit(1).fixedSize()
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.navy.opacity(0x24 / 255.0))
                    if cf != nil {
                        Capsule().fill(LinearGradient(colors: [IntensityColours.from, IntensityColours.mix(x)], startPoint: .leading, endPoint: .trailing))
                            .frame(width: g.size.width * max(0.04, x))
                    }
                }
            }
            .frame(height: 11)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cf.map { "Tidal intensity: coefficient \($0) of 120" } ?? "Tidal intensity: not known yet")
    }

    static func day(_ d: Date, _ tz: TimeZone, weekday: Bool = true) -> String {
        let fm = DateFormatter(); fm.locale = Locale(identifier: "en_GB"); fm.timeZone = tz; fm.dateFormat = weekday ? "EEE d MMM" : "d MMM"
        return fm.string(from: d)
    }
}

/// One place: "Deal · Cloudy", icon and air temperature, the tide curve, then High and Low. Where the tide hardly moves
/// (Llançà) a wave line and Swell and Wind instead, as in William's original widget. seaOnly = no second place chosen:
/// the same beach's swell and wind.
struct PlaceColumn: View {
    let f: Forecast
    let at: Date
    var seaOnly = false
    /// Medium widget: the day's lowest water temperature beside the air temperature.
    var water = false

    var body: some View {
        let h = f.conditions(at: at), (icon, word) = WeatherIcon.symbol(h), tidal = !seaOnly && hasTide
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                // Medium widget: the water temperature takes the weather word's place (the icon shows the weather).
                Text(seaOnly ? "\(f.name) · Sea" : water ? f.name : "\(f.name) · \(word)").font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.7)
                if water, let w = f.coldestWater(on: at) {
                    Spacer(minLength: 2)
                    HStack(spacing: 2) { Image(systemName: "water.waves"); Text(Units.celsius(w)) }.font(.system(size: 13)).lineLimit(1).fixedSize()
                        .accessibilityElement(children: .ignore).accessibilityLabel("Water \(Units.celsius(w))")
                }
            }
            HStack(spacing: 8) {
                Image(systemName: seaOnly ? "water.waves" : icon).font(.system(size: 26)).symbolRenderingMode(.monochrome)
                Text(seaOnly ? (h?.waveMaxM.map { "<" + Units.waves($0) } ?? "–") : (h?.airC.map(Units.celsius) ?? "–"))
                    .font(.system(size: 30, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            }
            if tidal { TideCurve(f: f, now: at).frame(height: 24) } else { WaveLine().frame(height: 24) }
            Group {
                if tidal {
                    turns("High", .high); turns("Low", .low)
                } else {
                    line("Swell", h?.waveMaxM.map { "up to " + Units.waves($0) + (h?.wavePeriodS.map { " @" + Units.seconds($0) } ?? "") } ?? "–")
                    line("Wind", h?.windKmh.map { k in windRange(k, h?.gustKmh) + (h?.windFromDeg.map { " " + Units.compass($0) } ?? "") } ?? "–")
                }
            }
            .font(.system(size: 14)).lineLimit(1).minimumScaleFactor(0.7).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Enough tide to show: the day's highs and lows at least half a metre apart.
    private var hasTide: Bool {
        let d = f.tides(on: at)
        guard let hi = d.filter({ $0.type == .high }).map(\.heightM).max(), let lo = d.filter({ $0.type == .low }).map(\.heightM).min() else { return false }
        return hi - lo >= 0.5
    }

    private func turns(_ label: String, _ kind: TideTurn.Kind) -> some View {
        let ts = f.tides(on: at).filter { $0.type == kind }.prefix(2).map { Units.clock($0.t, in: f.zone) }
        return line(label, ts.isEmpty ? "–" : ts.joined(separator: " & "))
    }

    private func line(_ name: String, _ value: String) -> some View { Text(name + " " + value) }

    private func windRange(_ k: Double, _ g: Double?) -> String {
        let a = Units.knotsValue(fromKmh: k), b = g.map { Units.knotsValue(fromKmh: $0) }
        return (b.map { $0 > a ? "\(a)-\($0)" : "\(a)" } ?? "\(a)") + "kn"
    }
}

/// A gentle wave line for places with hardly any tide (William's original widget).
struct WaveLine: View {
    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            for i in 0...60 {
                let x = size.width * Double(i) / 60, y = size.height * 0.5 + sin(Double(i) / 60 * .pi * 8) * 2.2
                i == 0 ? p.move(to: CGPoint(x: x, y: y)) : p.addLine(to: CGPoint(x: x, y: y))
            }
            ctx.stroke(p, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}

/// The scene: sea from the beach with stream arrows, the Streams strip at the top, round Wind and Swell badges, the beach
/// with the Tide strip and the flat compass strip (no person, William 21 Dec 2026).
struct LargeScene: View {
    let f: Forecast
    let at: Date
    /// Small and medium widgets: shorter strip words, smaller badges, no compass strip.
    var compact = false
    /// Small widget: the shortest words ("Slack about 17:23", "Tide · Low 20:34"); the arrows already show the direction.
    var tiny = false

    var body: some View {
        let h = f.conditions(at: at), s = f.stream(at: at)
        GeometryReader { g in
            let w = g.size.width, ht = g.size.height, shore = ht * 0.70
            // Badge size from the open sea between the Streams pill and the shore, so an arrowhead pointing straight up or
            // down never meets either (small phones get smaller badges).
            let top = compact ? 22.0 : 26.0
            let r = max(compact ? 15 : 19, min(27, (shore - top) / 2.45))   // the original widget's size (~27pt) where the scene allows
            ZStack(alignment: .topLeading) {
                Canvas { ctx, size in
                    // Sea: deep blue to turquoise, soft streaks.
                    let sea = Path(CGRect(x: 0, y: 0, width: size.width, height: shore + 4))
                    ctx.fill(sea, with: .linearGradient(Gradient(colors: [Color(red: 0.16, green: 0.42, blue: 0.62), Color(red: 0.37, green: 0.72, blue: 0.78)]),
                                                        startPoint: .zero, endPoint: CGPoint(x: 0, y: shore)))
                    for i in 0..<7 {
                        let y = 26 + Double(i) * (shore - 30) / 7
                        var p = Path(); p.move(to: CGPoint(x: 0, y: y))
                        for x in stride(from: 0.0, through: size.width + 12, by: 12) { p.addLine(to: CGPoint(x: x, y: y + sin(x / 40 + Double(i)) * 1.5)) }
                        ctx.stroke(p, with: .color(Color(red: 0.10, green: 0.30, blue: 0.48).opacity(0.35)), lineWidth: 2)
                    }
                    // Stream arrows lie flat on the sea; size follows the stream's strength (never a speed in words).
                    if let s, f.noStreams == nil {
                        let len = 8 + 10 * s.strength, dir: Double = s.towardsLeft ? -1 : 1
                        for row in 0..<4 {
                            let cols = max(3, Int(size.width / 60))
                            for col in 0..<cols {
                                let x = (Double(col) + (row % 2 == 0 ? 0.25 : 0.75)) * size.width / Double(cols), y = 34 + Double(row) * (shore - 40) / 4
                                var a = Path()
                                a.move(to: CGPoint(x: x - dir * len / 2, y: y)); a.addLine(to: CGPoint(x: x + dir * len / 2, y: y))
                                a.move(to: CGPoint(x: x + dir * (len / 2 - 4), y: y - 3)); a.addLine(to: CGPoint(x: x + dir * len / 2, y: y))
                                a.addLine(to: CGPoint(x: x + dir * (len / 2 - 4), y: y + 3))
                                ctx.stroke(a, with: .color(Theme.stream.opacity(0.85)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                            }
                        }
                    }
                    // Beach with a white waterline.
                    var sand = Path(); sand.move(to: CGPoint(x: 0, y: shore + 3))
                    sand.addQuadCurve(to: CGPoint(x: size.width, y: shore - 3), control: CGPoint(x: size.width / 2, y: shore + 10))
                    sand.addLine(to: CGPoint(x: size.width, y: size.height)); sand.addLine(to: CGPoint(x: 0, y: size.height)); sand.closeSubpath()
                    ctx.fill(sand, with: .color(Theme.sand))
                    var line = Path(); line.move(to: CGPoint(x: 0, y: shore + 3))
                    line.addQuadCurve(to: CGPoint(x: size.width, y: shore - 3), control: CGPoint(x: size.width / 2, y: shore + 10))
                    ctx.stroke(line, with: .color(.white), lineWidth: 3)
                }
                HStack(spacing: w * (compact ? 0.08 : 0.18)) {
                    ElementBadge(name: "Wind", lines: windLines(h), fill: Theme.wind, rim: Theme.navy, ink: Theme.navy,
                                 travelling: h?.windKmh != nil ? h?.windFromDeg : nil, facing: f.facesDeg, radius: r, fontSize: r * 0.45, dotted: false, reachFactor: 1.35, lineSpacing: 0, maxShift: 3.5)
                    ElementBadge(name: "Swell", lines: swellLines(h), fill: Theme.swell, rim: .white, ink: .white,
                                 travelling: h?.waveMaxM != nil ? h?.waveFromDeg : nil, facing: f.facesDeg, radius: r, fontSize: r * 0.45, dotted: false, reachFactor: 1.35, lineSpacing: 0, maxShift: 3.5)
                }
                // Centred in the open sea below the Streams pill (which is drawn on top, so an arrowhead never hides it).
                .frame(width: w).position(x: w / 2, y: top + (shore - top) / 2)
                pill(streamsText, fill: Theme.stream).frame(maxWidth: w - 16, alignment: .leading).padding(.leading, 6).padding(.top, 5)
                HStack(alignment: .bottom, spacing: 10) {
                    pill(tideText, fill: Theme.tide)
                    Spacer(minLength: 0)
                    if !compact { CompassStrip(facing: f.facesDeg).frame(width: min(110, w * 0.30), height: 22) }
                }
                .padding(.horizontal, compact ? 5 : 6).frame(width: w).position(x: w / 2, y: ht - (compact ? 13 : 15))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    /// The element's name bold, the rest regular (design rule; William's original widget).
    private func pill(_ text: String, fill: Color) -> some View {
        let name = text.prefix { $0 != " " }, rest = text.dropFirst(name.count)
        return (Text(name).bold() + Text(rest)).font(.system(size: compact ? 11 : 12.5)).lineLimit(1).minimumScaleFactor(0.7)
            .padding(.horizontal, 8).padding(.vertical, 3).background(fill, in: Capsule()).foregroundStyle(Theme.navy)
    }

    private var streamsText: String {
        if f.streamsUnsure == true { return compact ? "Streams not confirmed" : "Streams times not confirmed here yet" }
        if f.noStreams != nil { return compact ? "Streams almost none" : "Streams almost none at this beach" }
        guard let s = f.stream(at: at) else { return "Streams" }
        let then = s.towardsLeft ? (f.streams?.right ?? "") : (f.streams?.left ?? "")
        // Slack times are approximate (William, 23 Dec 2026), hence "about".
        // "about": stream times are approximate (William, 23 Dec 2026).
        if tiny { return "Slack about \(Units.clock(s.slackAt, in: f.zone))" }
        if compact { return "Streams \(Self.short(f.streamDirection(s))) · slack about \(Units.clock(s.slackAt, in: f.zone))" }
        return "Streams flowing \(f.streamDirection(s)) · slack about \(Units.clock(s.slackAt, in: f.zone)), then \(then)"
    }

    /// "north-east" -> "NE" for the compact strips.
    static func short(_ d: String) -> String {
        let m = ["north": "N", "south": "S", "east": "E", "west": "W"]
        let parts = d.lowercased().split(separator: "-").map { m[String($0)] }
        return parts.allSatisfy { $0 != nil } && !parts.isEmpty ? parts.map { $0! }.joined() : d
    }

    private var tideText: String {
        guard let t = f.tide(at: at) else { return "Tide" }
        if tiny { return "Tide · \(t.rising ? "High" : "Low") \(Units.clock(t.next.t, in: f.zone))" }
        if compact { return "Tide \(t.rising ? "rising" : "falling") · \(t.rising ? "High" : "Low") \(Units.clock(t.next.t, in: f.zone))" }
        return "Tide \(t.rising ? "rising" : "falling") · \(t.rising ? "High" : "Low") in \(Units.duration(t.next.t.timeIntervalSince(at)))"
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

/// The flat compass strip: the way you face in the middle, 90° either side, ticks every 15°, N NE E … labels (web app).
struct CompassStrip: View {
    let facing: Double
    var body: some View {
        Canvas { ctx, size in
            let names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
            let x = { (deg: Double) in size.width / 2 + (deg - facing) / 180 * size.width }
            var ticks = Path()
            var d = (facing - 90).rounded(.up)
            while d <= facing + 90 {
                let n = ((Int(d) % 360) + 360) % 360
                if n % 15 == 0 {
                    let big = n % 45 == 0
                    ticks.move(to: CGPoint(x: x(d), y: size.height)); ticks.addLine(to: CGPoint(x: x(d), y: size.height - (big ? 6 : 3)))
                    if big {
                        ctx.draw(Text(names[n / 45]).font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.navy),
                                 at: CGPoint(x: x(d), y: size.height - 13))
                    }
                }
                d += 1
            }
            ctx.stroke(ticks, with: .color(Theme.navy), lineWidth: 1)
            var ptr = Path()   // the way you face
            ptr.move(to: CGPoint(x: size.width / 2, y: size.height - 7)); ptr.addLine(to: CGPoint(x: size.width / 2 - 3.5, y: size.height))
            ptr.addLine(to: CGPoint(x: size.width / 2 + 3.5, y: size.height)); ptr.closeSubpath()
            ctx.fill(ptr, with: .color(Theme.navy))
        }
        .accessibilityLabel("Facing \(Units.compass(facing))")
    }
}

/// Small widget (William, 27 Dec 2026: "the two smaller widgets can be improved"), in the large widget's style: the beach,
/// weather and air temperature, the tide curve, then the scene.
struct SmallWidgetView: View {
    let f: Forecast
    let at: Date
    var body: some View {
        let h = f.conditions(at: at), (icon, word) = WeatherIcon.symbol(h)
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text(f.name).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 2)
                Image(systemName: icon).font(.system(size: 14)).accessibilityLabel(word)
                Text(h?.airC.map(Units.celsius) ?? "–").font(.system(size: 16, weight: .bold)).lineLimit(1).fixedSize()
            }
            // The 3D Forecast scene is the star (William, 27 Dec 2026), so it takes all the room left; the tide curve is
            // left out (the Tide strip gives the next turn).
            LargeScene(f: f, at: at, compact: true, tiny: true)
        }
        .foregroundStyle(Theme.navy)
    }
}

/// Medium widget: the large widget's left place column beside the scene.
struct MediumWidgetView: View {
    let f: Forecast
    let at: Date
    var body: some View {
        HStack(spacing: 10) {
            PlaceColumn(f: f, at: at, water: true)
            .frame(width: 128, alignment: .leading)
            LargeScene(f: f, at: at, compact: true, tiny: true)
        }
        .foregroundStyle(Theme.navy)
    }
}
