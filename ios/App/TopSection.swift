import SwiftUI
import WidgetKit
import ForecastKit

// The top of the forecast screen, laid out like the web app (William, 27 Dec 2026: "the layout at the top of the app is
// completely different to the web app, which is the one I want"). Sizes and colours follow style.css:
// .top, .place, .search-row, .tide-curve, .turns, .wx, .facts, .gauge, .sky and .daterow.

/// Dotted underline under an element's name only, never the number (William, 20 Dec 2026).
struct DottedName: View {
    let text: String
    var body: some View {
        Text(text).bold().foregroundStyle(Theme.navy)
            .overlay(alignment: .bottom) {
                Line().stroke(Theme.navy.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [1.5, 2.5])).frame(height: 1.5).offset(y: 3)
            }
    }
    struct Line: Shape { func path(in r: CGRect) -> Path { Path { p in p.move(to: CGPoint(x: 0, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)) } } }
}

/// ☰ left, Tide School logo right (web .top).
struct TopBar: View {
    let menu: () -> Void
    var body: some View {
        HStack {
            Button(action: menu) {
                Image(systemName: "line.3.horizontal").font(.system(size: 22, weight: .semibold)).frame(width: 44, height: 44)
            }
            .padding(.leading, -10)
            .accessibilityLabel("Menu")
            Spacer()
            Image("Logo").resizable().frame(width: 44, height: 44).clipShape(Circle()).accessibilityLabel("Tide School")
        }
    }
}

/// Favourites are kept on this phone only (web tc-fav), shared with the beach finder's stars.
enum Favourites {
    static let key = "tc-fav"
    static var all: [String] { UserDefaults.standard.stringArray(forKey: key) ?? [] }
    static func has(_ k: String) -> Bool { all.contains(k) }
    @discardableResult static func toggle(_ k: String) -> Bool {
        var l = all; let on = !l.contains(k)
        if on { l.append(k) } else { l.removeAll { $0 == k } }
        UserDefaults.standard.set(l, forKey: key); share(); return on
    }
    /// The large widget's top-right beach is the first favourite that isn't the beach on screen, so favourites are
    /// copied where the widget can read them.
    static func share() {
        UserDefaults(suiteName: ForecastClient.appGroup)?.set(all, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// Left half: the location box with its star, the tide curve, then the day's highs and lows. Right half: weather icon and
/// air temperature, then Water Temp and Visibility, each tappable (web .place).
struct PlaceHeader: View {
    let f: Forecast
    let now: Date
    let search: () -> Void
    let fact: (String) -> Void
    @State private var fav = false
    private var narrow: Bool { UIScreen.main.bounds.width < 380 }   // web: 14px facts on phones under 380px wide

    var body: some View {
        let hn = f.conditions(at: now)
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .trailing) {
                    Button(action: search) {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass").font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.ink2)
                            Text(f.name).font(.system(size: 17, weight: .semibold)).lineLimit(1).truncationMode(.tail)
                            Spacer(minLength: 0)
                        }
                        .padding(.leading, 12).padding(.trailing, 42)
                        .frame(minHeight: 44)
                        .background(Theme.boxFill, in: Capsule())
                        .overlay(Capsule().stroke(Theme.boxLine, lineWidth: 1.5))
                    }
                    .accessibilityLabel("Location: \(f.name). Search for a beach")
                    Button { fav = Favourites.toggle(f.beach) } label: {
                        Image(systemName: fav ? "star.fill" : "star").font(.system(size: 20))
                            .foregroundStyle(fav ? Theme.fav : Theme.boxLine).frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("\(f.name): favourite").accessibilityAddTraits(fav ? .isSelected : [])
                }
                .padding(.trailing, -30)   // reaches a little into the free space left of the weather, as on the web
                .zIndex(1)
                TideCurve(f: f, now: now).frame(height: 28).padding(.top, 14).padding(.bottom, 6)
                TideLines(f: f, now: now)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 2) {
                Button { fact("weather") } label: {   // one dotted line under both: tap for the hour's weather (William, 30 Dec 2026)
                    HStack(spacing: 8) {
                        WeatherIcon(h: hn)
                        Text(hn?.airC.map(Units.celsius) ?? "–").font(.system(size: 32, weight: .bold)).monospacedDigit()
                    }
                    .frame(minHeight: 44)
                    .overlay(alignment: .bottom) {
                        DottedName.Line().stroke(Theme.navy.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [1.5, 2.5])).frame(height: 1.5)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Weather: \(Readings.skyWord(hn) ?? "no forecast")\(hn?.airC.map { ", " + Units.celsius($0) } ?? "")")
                .accessibilityHint("Opens the detailed weather")
                .padding(.bottom, 4)
                factRow("Water Temp", "water", f.coldestWater(on: now).map(Units.celsius))
                // UV Index and Air Pressure are in the Weather pop-up (William, 30 Dec 2026).
                factRow("Visibility", "vis", hn?.visibilityKm.map { Readings.seeing($0).replacingOccurrences(of: " miles", with: "mi") })
                SkyLines(f: f, shown: now, narrow: narrow).padding(.top, 3)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .onAppear { fav = Favourites.has(f.beach) }
        .onChange(of: f.beach) { _, k in fav = Favourites.has(k) }
    }

    private func factRow(_ name: String, _ key: String, _ value: String?) -> some View {
        Button { fact(key) } label: {
            HStack(spacing: 4) {
                DottedName(text: name + ":")
                Text(value ?? "–").foregroundStyle(Theme.ink2).monospacedDigit()
            }
            .font(.system(size: narrow ? 14 : 15)).lineLimit(1).padding(.vertical, 2)
        }
        .buttonStyle(.plain)
    }
}

/// "High 01:01 (6.4m) · 13:22 (6.5m)" then "Low …": today's turns in clock order. Heights always shown (William): in
/// brackets if they fit, else "01:01 6.4m", shrinking a little before anything is dropped (web .turns).
struct TideLines: View {
    let f: Forecast
    let now: Date
    var body: some View {
        let day = f.tides(on: now)
        ViewThatFits(in: .horizontal) {
            lines(day, brackets: true)
            lines(day, brackets: false)
        }
        .font(.system(size: 15)).monospacedDigit()
    }
    private func lines(_ day: [TideTurn], brackets: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            line("High", day.filter { $0.type == .high }, brackets)
            line("Low", day.filter { $0.type == .low }, brackets)
        }
        .lineLimit(1).minimumScaleFactor(brackets ? 1 : 0.7)
    }
    private func line(_ label: String, _ ts: [TideTurn], _ brackets: Bool) -> some View {
        let s = ts.prefix(2).map { Units.clock($0.t, in: f.zone) + (brackets ? " (\(Units.metres($0.heightM)))" : " " + Units.metres($0.heightM)) }.joined(separator: " · ")
        return (Text(label).bold().foregroundStyle(Theme.navy) + Text(" " + (s.isEmpty ? "–" : s)).foregroundStyle(Theme.ink2))
    }
}

/// The moon as seen from the UK: lit on the right while waxing, on the left while waning (web moonSVG).
struct MoonIcon: View {
    let age: Double
    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2, cx = size.width / 2, cy = size.height / 2
            let p = age / Sky.synodic, k = cos(2 * .pi * p), wax = p < 0.5
            let disk = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
            ctx.fill(disk, with: .color(Theme.navy))
            var lit = Path()
            let steps = 40
            for i in 0...steps {   // the limb, top to bottom
                let a = -Double.pi / 2 + .pi * Double(i) / Double(steps)
                let pt = CGPoint(x: cx + (wax ? 1 : -1) * r * cos(a), y: cy + r * sin(a))
                i == 0 ? lit.move(to: pt) : lit.addLine(to: pt)
            }
            for i in stride(from: steps, through: 0, by: -1) {   // the terminator, back up
                let a = -Double.pi / 2 + .pi * Double(i) / Double(steps)
                lit.addLine(to: CGPoint(x: cx + (wax ? 1 : -1) * k * r * cos(a), y: cy + r * sin(a)))
            }
            lit.closeSubpath()
            ctx.fill(lit, with: .color(Color(red: 1, green: 0xF6 / 255, blue: 0xD5 / 255)))
            ctx.stroke(disk.insetBy(r * 0.04), with: .color(Theme.navy), lineWidth: max(1, r * 0.09))
        }
        .accessibilityLabel(Sky.moonName(age))
    }
}
private extension Path { func insetBy(_ d: CGFloat) -> Path { Path(ellipseIn: boundingRect.insetBy(dx: d, dy: d)) } }

/// Moon icon, "Today's Tidal Intensity" (dotted, tappable) and a calm red bar from the tidal coefficient, no number (web .gauge).
struct IntensityRow: View {
    let f: Forecast
    let shown: Date
    let open: () -> Void
    var body: some View {
        let cf = f.coefficient(on: shown), x = cf.map { max(0, min(1, (Double($0) - 20) / 100)) } ?? 0
        Button(action: open) {
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    MoonIcon(age: Sky.moonAge(shown)).frame(width: 15, height: 15)
                    DottedName(text: Readings.dayWord(shown, f) + " Tidal Intensity").font(.system(size: 16, weight: .semibold))
                }
                .lineLimit(1).fixedSize()
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.navy.opacity(0x24 / 255.0))
                        if cf != nil {
                            Capsule().fill(LinearGradient(colors: [Self.from, Self.mix(x)], startPoint: .leading, endPoint: .trailing))
                                .frame(width: g.size.width * max(0.04, x))
                        }
                    }
                }
                .frame(height: 12)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(cf.map { "Today's tidal intensity: coefficient \($0) of 120" } ?? "Today's tidal intensity: not known yet")
    }
    static let from = IntensityColours.from
    static func mix(_ t: Double) -> Color { IntensityColours.mix(t) }
}

/// Under Visibility: sunrise and sunset, then moonrise and moonset in time order on the line below (web .sky; William, 30 Dec 2026).
struct SkyLines: View {
    let f: Forecast
    let shown: Date
    let narrow: Bool
    var body: some View {
        if let lat = f.lat, let lon = f.lon {
            let t0 = f.midnight(shown), s = Sky.sun(t0.addingTimeInterval(12 * 3600), lat: lat, lon: lon), m = Sky.moon(t0, lat: lat, lon: lon)
            let moon = [("moonrise", m.rise, "Moonrise"), ("moonset", m.set, "Moonset")].sorted { ($0.1 ?? .distantFuture) < ($1.1 ?? .distantFuture) }
            Grid(alignment: .leading, horizontalSpacing: narrow ? 8 : 12, verticalSpacing: 3) {
                GridRow { item("sunrise", s.rise, "Sunrise"); item("sunset", s.set, "Sunset") }
                GridRow { ForEach(moon, id: \.0) { item($0.0, $0.1, $0.2) } }
            }
            .font(.system(size: narrow ? 14 : 15)).monospacedDigit()
        }
    }
    private func item(_ symbol: String, _ t: Date?, _ label: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 18, weight: .regular))
            Text(t.map { Units.clock($0, in: f.zone) } ?? "–")
        }
        .lineLimit(1).fixedSize()
        .accessibilityElement(children: .ignore).accessibilityLabel("\(label) \(t.map { Units.clock($0, in: f.zone) } ?? "not today")")
    }
}

/// ‹ Sun 27 Dec › and ‹ 15:02 › boxes, then Now (grey when already showing now) (web .daterow).
struct DateTimeRow: View {
    let f: Forecast
    let shown: Date
    let atNow: Bool
    let lastHour: Date
    let step: (TimeInterval) -> Void
    let pick: () -> Void
    let now: () -> Void
    var body: some View {
        let h0 = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / 3600) * 3600)
        let base = atNow ? h0 : shown, noNext = base.addingTimeInterval(3600) > lastHour
        HStack(spacing: 8) {
            stepper(Self.day(shown, f.zone), label: "date", prevOff: atNow, nextOff: noNext, by: 86400)
            stepper(Units.clock(shown, in: f.zone), label: "time", prevOff: atNow, nextOff: noNext, by: 3600)
                .frame(maxWidth: 150)
            Button(action: now) {
                Text("Now").font(.system(size: 16, weight: .semibold)).lineLimit(1).fixedSize().padding(.horizontal, 14).frame(minHeight: 44)
                    .foregroundStyle(atNow ? Theme.ink2 : Theme.tideSchoolYellow)
                    .background(atNow ? Theme.navy.opacity(0x26 / 255.0) : Theme.navy, in: Capsule())
            }
            .disabled(atNow)
            .accessibilityLabel("Back to now")
        }
    }
    private func stepper(_ value: String, label: String, prevOff: Bool, nextOff: Bool, by: TimeInterval) -> some View {
        HStack(spacing: 0) {
            Button { step(-by) } label: { Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold)).frame(width: 28, height: 42) }
                .disabled(prevOff).opacity(prevOff ? 0.25 : 1)
                .accessibilityLabel(by > 3600 ? "Previous day" : "An hour earlier")
            Button(action: pick) {
                Text(value).font(.system(size: 16, weight: .semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, minHeight: 42)
            }
            .accessibilityLabel("Choose the \(label)")
            Button { step(by) } label: { Image(systemName: "chevron.right").font(.system(size: 16, weight: .bold)).frame(width: 28, height: 42) }
                .disabled(nextOff).opacity(nextOff ? 0.25 : 1)
                .accessibilityLabel(by > 3600 ? "Next day" : "An hour later")
        }
        .foregroundStyle(Theme.navy)
        .background(Theme.boxFill, in: Capsule())
        .overlay(Capsule().stroke(Theme.boxLine, lineWidth: 1.5))
    }
    static func day(_ t: Date, _ zone: TimeZone) -> String {
        let df = DateFormatter(); df.locale = Locale(identifier: "en_GB"); df.timeZone = zone; df.dateFormat = "EEE d MMM"
        return df.string(from: t)
    }
}

/// The date and time dials (web picker): a day, then an hour, within the forecast's range.
struct TimePicker: View {
    @Environment(\.dismiss) private var dismiss
    let f: Forecast
    let start: Date
    let lastHour: Date
    let choose: (Date) -> Void
    @State private var day = 0
    @State private var hour = 0

    private var days: [Date] {
        var out: [Date] = []; var d = f.midnight(Date())
        while d <= lastHour { out.append(d); d = f.midnight(d.addingTimeInterval(30 * 3600)) }
        return out
    }
    private func hours(_ d: Date) -> [Date] {
        let h0 = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / 3600) * 3600)
        return (0..<25).map { d.addingTimeInterval(Double($0) * 3600) }.filter { f.dayKey($0) == f.dayKey(d) && $0 >= h0 && $0 <= lastHour }
    }

    var body: some View {
        let ds = days
        VStack(spacing: 12) {
            Text("Choose a time").font(.title3.bold()).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                Picker("Date", selection: $day) { ForEach(ds.indices, id: \.self) { Text(DateTimeRow.day(ds[$0], f.zone)).tag($0) } }
                    .pickerStyle(.wheel)
                let hs = ds.indices.contains(day) ? hours(ds[day]) : []
                Picker("Time", selection: $hour) { ForEach(hs.indices, id: \.self) { Text(Units.clock(hs[$0], in: f.zone)).tag($0) } }
                    .pickerStyle(.wheel)
            }
            if let last = ds.last {
                Text("The forecast runs to \(DateTimeRow.day(last, f.zone)) \(Units.clock(lastHour, in: f.zone)). Stream and tide forecasts are less certain further ahead.")
                    .font(.footnote).frame(maxWidth: .infinity, alignment: .leading)
            }
            Button {
                let hs = ds.indices.contains(day) ? hours(ds[day]) : []
                if hs.indices.contains(hour) { choose(hs[hour]) }
                dismiss()
            } label: {
                Text("Show").font(.system(size: 17, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(Theme.tideSchoolYellow).background(Theme.navy, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding().padding(.top, 30)
        .foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .closeBox { dismiss() }
        .onAppear {
            day = max(0, ds.firstIndex { f.dayKey($0) == f.dayKey(start) } ?? 0)
            let hs = ds.indices.contains(day) ? hours(ds[day]) : []
            hour = hs.firstIndex { $0 >= start.addingTimeInterval(-3599) } ?? 0
        }
        .onChange(of: day) { _, _ in hour = 0 }
    }
}

/// A pop-up in the web app's style: title, when and where, a slightly larger first paragraph, then the rest (web .sheet-card).
struct Reading: Identifiable {
    let id = UUID()
    let title: String
    let when: String
    let paragraphs: [String]
    var caveat: String? = nil
    /// "Learn more about wind" and the lesson it opens (web openLesson).
    var learn: String? = nil
    var lesson: [String: Any]? = nil
    /// The Weather pop-up: opens the reading behind a dotted row name, and the way back from it.
    var more: ((String) -> Reading)? = nil
    var back: (() -> Reading)? = nil
}

extension Reading {
    /// A pop-up from the web app (tcApp.read / tcApp.water): its HTML turned into ReadingView's paragraphs, keeping the web's
    /// styles: "### " heading, "@lead " the larger key point, "@when " small grey note, "@warn " orange-edged warning.
    init?(web d: [String: Any]) {
        guard let title = d["title"] as? String, let parts = d["parts"] as? [String] else { return nil }
        var ps = Self.paragraphs(parts.joined())
        if d["noLead"] as? Bool != true, !ps.contains(where: { $0.hasPrefix("@lead ") }), let i = ps.firstIndex(where: { !$0.hasPrefix("@") && !$0.hasPrefix("### ") }) {
            ps[i] = "@lead " + ps[i]   // web withLead: the first plain paragraph
        }
        self.init(title: title, when: d["when"] as? String ?? "", paragraphs: ps,
                  caveat: (d["disc"] as? String).map { Self.plain(Self.inline($0)) },
                  learn: d["learn"] as? String, lesson: d["lesson"] as? [String: Any])
    }
    static func paragraphs(_ html: String) -> [String] {
        let re = try! NSRegularExpression(pattern: "<(h3|p|li)([^>]*)>(.*?)</\\1>", options: [.dotMatchesLineSeparators, .caseInsensitive])
        let ns = html as NSString
        return re.matches(in: html, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            let tag = ns.substring(with: m.range(at: 1)).lowercased(), attrs = ns.substring(with: m.range(at: 2))
            var text = ns.substring(with: m.range(at: 3)).replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: .regularExpression)
            text = plain(inline(text)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return nil }
            if tag == "h3" { return "### " + text }
            if tag == "li" { return "• " + text }
            for c in ["lead", "when", "warn"] where attrs.contains(c) { return "@\(c) " + text }
            if attrs.contains("draft") { return "@when " + text }
            return text
        }
    }
    static func inline(_ s: String) -> String {
        s.replacingOccurrences(of: "</?(b|strong)>", with: "**", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
    }
    static func plain(_ s: String) -> String {
        [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&nbsp;", " "), ("&amp;", "&")].reduce(s) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
    }
}

struct ReadingView: View {
    @Environment(\.dismiss) private var dismiss
    @State var r: Reading
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(r.title).font(.system(size: 22, weight: .bold)).padding(.trailing, 50)
                if !r.when.isEmpty { Text(r.when).font(.system(size: 13)).foregroundStyle(Theme.ink2).padding(.bottom, 4) }
                ForEach(Array(r.paragraphs.enumerated()), id: \.offset) { _, p in
                    if p.hasPrefix("### ") {
                        Text(p.dropFirst(4)).font(.system(size: 16, weight: .bold)).padding(.top, 4)
                    } else if p.hasPrefix("@lead ") {
                        Text(.init(String(p.dropFirst(6)))).font(.system(size: 19)).padding(.bottom, 4)
                    } else if p.hasPrefix("@row ") {   // a line of the Weather list (web .wx-row): "Name\tvalue"
                        let kv = p.dropFirst(5).split(separator: "\t")
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            if kv.count > 2, let more = r.more {
                                Button { let from = r; r = more(String(kv[2])); r.back = { from } } label: { DottedName(text: String(kv[0])) }.buttonStyle(.plain)
                            } else {
                                Text(kv.first ?? "").bold()
                            }
                            Spacer(minLength: 0)
                            Text(kv.count > 1 ? kv[1] : "").monospacedDigit().multilineTextAlignment(.trailing)
                        }
                        .font(.system(size: 16)).padding(.bottom, 6)
                        .overlay(alignment: .bottom) { Rectangle().fill(Theme.navy.opacity(0.15)).frame(height: 1) }
                    } else if p.hasPrefix("@when ") {
                        Text(.init(String(p.dropFirst(6)))).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                    } else if p.hasPrefix("@warn ") {
                        Text(.init(String(p.dropFirst(6)))).font(.system(size: 16))
                            .padding(.vertical, 4).padding(.leading, 10).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.boxFill, in: UnevenRoundedRectangle(bottomTrailingRadius: 8, topTrailingRadius: 8))
                            .overlay(alignment: .leading) { Rectangle().fill(Color(red: 0xE0 / 255, green: 0x7B / 255, blue: 0)).frame(width: 4) }
                    } else {
                        Text(.init(p)).font(.system(size: 16))
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                if let c = r.caveat {   // P14 note, always last, above a thin line (web .disc-note)
                    Divider().overlay(Theme.navy.opacity(0x1F / 255.0)).padding(.top, 4)
                    Text(.init(c)).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                }
                if let back = r.back {   // web "Back to the weather"
                    Button { r = back() } label: {
                        Text("Back to the weather").font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 44)
                            .overlay(Capsule().stroke(Theme.navy, lineWidth: 1.5))
                    }
                    .padding(.top, 6)
                }
                if let l = r.learn, let d = r.lesson, let next = Reading(web: d) {   // web .learn-more
                    Button { r = next } label: {
                        Text(l).font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 44)
                            .overlay(Capsule().stroke(Theme.navy, lineWidth: 1.5))
                    }
                    .padding(.top, 6)
                }
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .topLeading)
            .id(r.id)   // a lesson opened from "Learn more" starts at the top
        }
        .foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .closeBox { dismiss() }
    }
}
