import SwiftUI
import ForecastKit

/// Water quality for the selected beach (web loadWq): the bundled yearly ratings (Web/water/ratings.json, copied from the repo at
/// build time; updated every December) and the water company's live storm overflow reports (or North Carolina's advisories),
/// read straight from their public services and checked again after 10 minutes. Never a reading of today's water.
@MainActor
@Observable
final class WaterStore {
    static let shared = WaterStore()
    private(set) var beach: String?
    private(set) var match: WaterQuality.Match?
    private(set) var live: WaterQuality.Live?
    private var point = (lat: 0.0, lon: 0.0)
    private static let ratings: WaterQuality.Ratings? = Bundle.main.url(forResource: "ratings", withExtension: "json", subdirectory: "Web/water")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(WaterQuality.Ratings.self, from: $0) }

    /// The Risk Awareness line at a moment, the same for every activity (rulebook Q5).
    func risk(at t: Date, _ f: Forecast) -> String? {
        guard beach == f.beach else { return nil }
        return WaterQuality.risk(at: t, match: match, live: live, timeZone: f.zone)
    }

    func load(_ f: Forecast) async {
        guard let lat = f.lat, let lon = f.lon else { return }
        if beach != f.beach {
            beach = f.beach; live = nil
            point = WaterQuality.point(key: f.beach, lat: lat, lon: lon)
            match = Self.ratings.flatMap { WaterQuality.match(key: f.beach, name: f.name, lat: lat, lon: lon, ratings: $0) }
        }
        guard let m = match, m.us || WaterQuality.feeds[m.company ?? ""] != nil else { return }
        if let l = live, Date().timeIntervalSince(l.at) < 600 { return }
        let key = f.beach, now = Date()
        let got: WaterQuality.Live
        do { got = m.us ? try await advisories(now) : try await releases(m.company!, now) }
        catch { got = .failed(at: now.addingTimeInterval(-480)) }   // try again in 2 minutes
        if beach == key { live = got }
    }

    // MARK: feeds (web wqReleases, wqAdvisories)

    private func query(_ base: String, _ p: [String: String]) async throws -> [[String: Any]] {
        var c = URLComponents(string: base + "/query")!
        c.queryItems = (["f": "json"].merging(p) { a, _ in a }).map { URLQueryItem(name: $0.key, value: $0.value) }
        var r = URLRequest(url: c.url!); r.timeoutInterval = 20
        let (d, resp) = try await URLSession.shared.data(for: r)
        guard (resp as? HTTPURLResponse)?.statusCode == 200, let j = try JSONSerialization.jsonObject(with: d) as? [String: Any],
              j["error"] == nil, let f = j["features"] as? [[String: Any]] else { throw URLError(.badServerResponse) }
        return f
    }
    private func around(_ km: Double) -> [String: String] {
        ["where": "1=1", "geometry": "\(point.lon),\(point.lat)", "geometryType": "esriGeometryPoint", "inSR": "4326", "outSR": "4326",
         "distance": String(km * 1000), "units": "esriSRUnit_Meter", "outFields": "*"]
    }
    private static func ms(_ v: Any?) -> Date? { (v as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) } }
    private func km(_ g: Any?) -> Double {
        guard let g = g as? [String: Any], let x = (g["x"] as? NSNumber)?.doubleValue, let y = (g["y"] as? NSNumber)?.doubleValue else { return .infinity }
        return WaterQuality.km(from: point, y, x)
    }

    private func releases(_ co: String, _ now: Date) async throws -> WaterQuality.Live {
        var list: [WaterQuality.Overflow] = [], top: Date?
        if co == "scottish" {
            var r = URLRequest(url: URL(string: WaterQuality.scotlandCopy)!); r.timeoutInterval = 20
            let (d, _) = try await URLSession.shared.data(for: r)
            guard let j = try JSONSerialization.jsonObject(with: d) as? [String: Any], let o = j["overflows"] as? [[Any]] else { throw URLError(.cannotParseResponse) }
            top = Self.ms(j["updated"])
            list = o.compactMap { a in
                guard a.count >= 6, let la = (a[0] as? NSNumber)?.doubleValue, let lo = (a[1] as? NSNumber)?.doubleValue else { return nil }
                let k = WaterQuality.km(from: point, la, lo)
                return k <= WaterQuality.overflowKm ? .init(status: (a[2] as? NSNumber)?.intValue, start: Self.ms(a[3]), end: Self.ms(a[4]), updated: Self.ms(a[5]), km: k) : nil
            }
        } else {
            guard let url = WaterQuality.feeds[co]?.url else { throw URLError(.unsupportedURL) }
            async let near = query(url, around(WaterQuality.overflowKm))
            async let newest = query(url, ["where": "1=1", "outStatistics": #"[{"statisticType":"max","onStatisticField":"LastUpdated","outStatisticFieldName":"newest"}]"#])
            let (n, s) = try await (near, newest)
            func low(_ a: Any?) -> [String: Any] { Dictionary(((a as? [String: Any]) ?? [:]).map { ($0.key.lowercased(), $0.value) }) { a, _ in a } }
            top = Self.ms(low(s.first?["attributes"])["newest"])
            list = n.map { x in
                let a = low(x["attributes"])
                return .init(status: (a["status"] as? NSNumber)?.intValue, since: Self.ms(a["statusstart"]), start: Self.ms(a["latesteventstart"]),
                             end: Self.ms(a["latesteventend"]), updated: Self.ms(a["lastupdated"]), km: km(x["geometry"]))
            }
        }
        guard let top, now.timeIntervalSince(top) <= WaterQuality.old else { throw URLError(.resourceUnavailable) }   // feed out of date
        return .releases(at: now, list: list.sorted { $0.km < $1.km })
    }

    private func advisories(_ now: Date) async throws -> WaterQuality.Live {
        let near = try await query(WaterQuality.northCarolina + "0", around(WaterQuality.overflowKm)).filter {
            let a = $0["attributes"] as? [String: Any]; return a?["LOCATION"] as? String == "OCEAN" && a?["Active"] as? String == "Yes"
        }
        guard !near.isEmpty else { throw URLError(.resourceUnavailable) }
        let ids = near.compactMap { ($0["attributes"] as? [String: Any])?["ASN"] as? String }.map { "'\($0)'" }.joined(separator: ",")
        let t = try await query(WaterQuality.northCarolina + "1", ["where": "ASN IN (\(ids))", "outFields": "Date", "orderByFields": "Date DESC",
                                                                   "resultRecordCount": "1", "returnGeometry": "false"])
        let points = near.map { x -> WaterQuality.TestPoint in
            let st = ((x["attributes"] as? [String: Any])?["Status"] as? String) ?? ""
            return .init(on: st != "No Advisory", status: st, km: km(x["geometry"]))
        }
        return .advisories(at: now, tested: Self.ms((t.first?["attributes"] as? [String: Any])?["Date"]), points: points.sorted { $0.km < $1.km })
    }
}

/// The test tube's pop-up (web openWater): the yearly rating, then live sewage releases (or advisories), then the note that
/// nobody measures the water live.
struct WaterQualityView: View {
    @Environment(\.dismiss) private var dismiss
    let forecast: Forecast
    private var store: WaterStore { WaterStore.shared }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Water quality").font(.title2.bold())
                if let m = store.match { content(m) } else { Text("We don't have water quality information for this beach yet.") }
            }
            .padding().padding(.top, 40)
        }
        .foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .closeBox { dismiss() }
        .task { await store.load(forecast) }
    }

    private let how = "This is a rating for the year, not a reading of today's water. It's worked out from samples taken over up to four bathing seasons."
    private func link(_ s: WaterQuality.Source?) -> Text {
        guard let s else { return Text("") }
        return Text(.init("[\(s.name)](\(s.url))"))
    }
    private var tz: TimeZone { forecast.zone }

    @ViewBuilder private func content(_ m: WaterQuality.Match) -> some View {
        Text(m.us ? "Swimming advisories" : "Yearly rating").font(.headline)
        if let o = m.own {
            Text(.init("**\(o.rating)**, the official \(String(o.year)) rating for \(o.at)" + (o.km >= 0.5 ? ". The samples are taken \(WaterQuality.kmWords(o.km).replacingOccurrences(of: " away", with: " along the coast"))" : "") + "."))
            Text(how)
            (Text("Excellent, Good, Sufficient or Poor. Source: ") + link(o.source) + Text(".")).font(.footnote)
        } else if m.us {
            Text("The US doesn't give beaches a yearly rating. North Carolina tests the water and posts a swimming advisory when there are too many bacteria: weekly from April to September, and less often in winter.")
            advisories(m)
        } else {
            Text("**No official rating.** We don't have a yearly rating for \(forecast.name). That doesn't tell you whether the water is clean.")
            if let n = m.near {
                Text("The nearest rated beach we have is **\(n.at)**, \(WaterQuality.kmWords(n.km)): **\(n.rating)** (\(String(n.year))). It's a different stretch of coast, so the water here may be cleaner or dirtier.")
                Text(how)
            } else {
                Text("The nearest rated beach we have is more than \(Int(WaterQuality.nearKm))km away, too far to tell you about the water here.")
            }
            (Text(m.near != nil ? "Excellent, Good, Sufficient or Poor. Source: " : "Source: ") + link(m.source) + Text(".")).font(.footnote)
        }
        if !m.us {
            Text("Sewage releases nearby").font(.headline)
            let co = m.company ?? ""
            if WaterQuality.feeds[co] != nil || WaterQuality.other[co] != nil { Text("Storm overflows can release rainwater mixed with untreated sewage after heavy rain.") }
            overflows(co)
        }
        Text("Nobody measures the water here live. Pollution can also come from rivers, streams, farmland and streets, most often after heavy rain, so \(m.us ? "no advisory" : "no reported release") doesn't mean clean water.")
            .font(.footnote)
    }

    @ViewBuilder private func overflows(_ co: String) -> some View {
        if let o = WaterQuality.other[co] {
            Text(.init("Live overflow reports aren't in the app for this beach yet. See [\(o.name)'s live map](\(o.url)).")).tint(Theme.navy)
        } else if let f = WaterQuality.feeds[co] {
            switch store.live {
            case nil: Text("Checking \(f.name)'s live reports…")
            case .failed?: Text("\(f.name)'s live reports can't be reached right now, so we can't say whether there has been a release.")
            case .releases(let at, let L)?:
                let by = { (s: WaterQuality.State) in L.filter { $0.state(at) == s } }
                let now = by(.now), recent = by(.recent), quiet = by(.none).count, off = by(.offline).count, warned = now.count + recent.count
                ForEach(Array(now.enumerated()), id: \.offset) { _, x in
                    Text(.init("**Releasing now**, \(WaterQuality.kmWords(x.km))" + (x.start.map { ", since \(WaterQuality.when($0, tz))" } ?? "") + "."))
                }
                ForEach(Array(recent.enumerated()), id: \.offset) { _, x in
                    Text("**Released in the last 48 hours**, \(WaterQuality.kmWords(x.km)). It ended \(x.end.map { WaterQuality.when($0, tz) } ?? "recently").")
                }
                if L.isEmpty { Text("\(f.name) lists no storm overflows within \(Int(WaterQuality.overflowKm))km of this beach.") }
                else if quiet > 0 {
                    Text("\(warned > 0 ? "\(quiet) other overflow\(quiet > 1 ? "s" : "")" : quiet > 1 ? "\(quiet) overflows" : "1 overflow") within \(Int(WaterQuality.overflowKm))km: no release reported in the last 48 hours.")
                }
                ForEach(Array(by(.unsure).enumerated()), id: \.offset) { _, x in
                    Text("One overflow, \(WaterQuality.kmWords(x.km)), has been listed as releasing since \((x.start ?? x.since).map { WaterQuality.when($0, tz) } ?? "some time ago"), but that report hasn't been updated since \(x.updated.map { WaterQuality.when($0, tz) } ?? "then"). We can't tell whether it's right.")
                }
                if off > 0 { Text("\(off) overflow monitor\(off > 1 ? "s aren't" : " isn't") reporting, so we can't say whether there has been a release there.") }
                Text("From \(f.name), checked \(WaterQuality.clock(at, tz)). Reports come from automatic monitors: they can be wrong or late, and don't say how much was released.").font(.footnote)
            case .advisories?: EmptyView()
            }
        } else {
            Text("We haven't found a live public report of sewage releases for this area.")
        }
    }

    @ViewBuilder private func advisories(_ m: WaterQuality.Match) -> some View {
        switch store.live {
        case nil: Text("Checking the state's results…")
        case .failed?: Text("The state's results can't be reached right now, so we can't say whether there is an advisory.")
        case .advisories(let at, let tested, let points)?:
            let on = points.filter(\.on)
            if on.isEmpty { Text("**No advisory** at the \(points.count) ocean test point\(points.count > 1 ? "s" : "") within \(Int(WaterQuality.overflowKm))km.") }
            ForEach(Array(on.enumerated()), id: \.offset) { _, p in
                Text("**\(p.status == "Advisory" ? "Swimming advisory" : p.status)** at a test point \(WaterQuality.kmWords(p.km)).")
            }
            if let t = tested {
                let f: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.timeZone = tz; f.dateFormat = "EEEE d MMMM"; return f }()
                Text("The latest test was on \(f.string(from: t)). The water can change between tests.")
            }
            (Text("Source: ") + link(m.usSource) + Text(", checked \(WaterQuality.clock(at, tz)).")).font(.footnote)
        case .releases?: EmptyView()
        }
    }
}

/// The web app's Water Quality warning icon (app.js WARN.water, 64×64): a test tube, part full, with bubbles. White, stroke 3.
struct WaterQualityIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 64
            func p(_ build: (inout Path) -> Void) -> Path { var x = Path(); build(&x); return x.applying(CGAffineTransform(scaleX: s, y: s)) }
            let fill = p { x in
                x.move(to: CGPoint(x: 25, y: 29)); x.addCurve(to: CGPoint(x: 32, y: 29), control1: CGPoint(x: 27.3, y: 27), control2: CGPoint(x: 29.7, y: 27))
                x.addCurve(to: CGPoint(x: 39, y: 29), control1: CGPoint(x: 34.3, y: 31), control2: CGPoint(x: 36.7, y: 31))
                x.addLine(to: CGPoint(x: 39, y: 47)); x.addArc(center: CGPoint(x: 32, y: 47), radius: 7, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
                x.closeSubpath()
            }
            ctx.fill(fill, with: .color(.white))
            for (cx, cy, r) in [(30.0, 38.0, 1.8), (34.5, 45.0, 2.2)] {
                ctx.fill(p { $0.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)) }, with: .color(FloodWarningView.red))
            }
            let glass = p { x in
                x.move(to: CGPoint(x: 22, y: 6)); x.addLine(to: CGPoint(x: 42, y: 6))
                x.move(to: CGPoint(x: 25, y: 6)); x.addLine(to: CGPoint(x: 25, y: 47))
                x.addArc(center: CGPoint(x: 32, y: 47), radius: 7, startAngle: .degrees(180), endAngle: .zero, clockwise: true)
                x.addLine(to: CGPoint(x: 39, y: 6))
            }
            ctx.stroke(glass, with: .color(.white), style: StrokeStyle(lineWidth: 3 * s, lineCap: .round, lineJoin: .round))
        }
    }
}
