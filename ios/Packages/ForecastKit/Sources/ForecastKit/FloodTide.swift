import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Rising Tide warning (William, 23 Dec 2026; called Flood Tide until 24 Dec; rulebook T5). Ported from the web app (app.js: inFloodPlace, floodLevel, floodRising).
// In any bay or by cliffs (UK, Ireland, Channel Islands), while the tide there is rising (from low water to high water),
// a gentle red screen says "Warning Flood Tide". Places: the repo's flood/ tiles (OpenStreetMap via Overture, ODbL).

public enum FloodWarning {
    public static let title = "Warning"
    public static let subtitle = "Flood Tide"   // Flood Tide, then Rising Tide (24 Dec), Flood Tide again from 26 Dec 2026 (William: emphasise the risk; storm surge is "Storm Surge")
    /// The notification's title and the screen's heading (William, 28 Dec 2026: "Warning: Flood Tide").
    public static let heading = "\(title): \(subtitle)"
    public static let text = text(at: nil, highWater: nil)
    /// William's wording (28 Dec 2026): when the tide is rising until (so people know when the danger passes), then the risk.
    /// `place` is a location picked in the app ("The tide at Portland Bill..."); nil where the phone is. `highWater` is the local
    /// high water as "15:40", said as "about" because the model can run a little early or late.
    public static func text(at place: String?, highWater: String?) -> String {
        "The tide\(place.map { " at \($0)" } ?? "") is rising\(highWater.map { " until high tide at about \($0)" } ?? ""). If you are on the beach there is a risk of getting cut off by the tide."
    }
    /// One warning per rising tide (William, 28 Dec 2026: "only pop up once, at the beginning of the Flood Tide"): a high water
    /// within this of one already warned about is the same tide.
    public static let sameTide: TimeInterval = 2 * 3600
    /// ...and not within this distance of where it was closed.
    public static let quietMetres: Double = 1000
    /// After X or OK, it doesn't warn again for this long (one rising tide) within `quietMetres`, as in the web app.
    public static let quiet: TimeInterval = 6.5 * 3600
}

/// One half-degree tile of Rising Tide places: stretches of high water line, sea on the LEFT.
public struct FloodTile: Sendable {
    /// Each line as points (lat, lon) in degrees.
    public let lines: [[(lat: Double, lon: Double)]]

    /// Decodes the tile format: each line `[lat, lon, dlat, dlon, ...]` in 1/10000 degrees, each point relative to the one before.
    public init(json: Data) throws {
        let raw = try JSONDecoder().decode([[Int]].self, from: json)
        lines = raw.map { l in
            var y = 0, x = 0, out: [(lat: Double, lon: Double)] = []
            for i in stride(from: 0, to: l.count - 1, by: 2) {
                if i == 0 { y = l[0]; x = l[1] } else { y += l[i]; x += l[i + 1] }
                out.append((Double(y) / 1e4, Double(x) / 1e4))
            }
            return out
        }
    }

    public init(lines: [[(lat: Double, lon: Double)]]) { self.lines = lines }

    public static func key(lat: Double, lon: Double) -> String { "\(Int(floor(lat * 2)))_\(Int(floor(lon * 2)))" }

    /// The tiles to load around a spot (covers a spot near a tile edge).
    public static func keys(around lat: Double, _ lon: Double) -> Set<String> {
        var k = Set<String>()
        for a in [-0.01, 0.01] { for o in [-0.015, 0.015] { k.insert(key(lat: lat + a, lon: lon + o)) } }
        return k
    }
}

public enum FloodPlaces {
    /// In a place = up to 600m out to sea from its high water line (the sands bared at low tide) or 100m inland,
    /// plus up to 100m when the phone is unsure of its position.
    public static func contains(lat: Double, lon: Double, accuracy: Double = 0, in tiles: [FloodTile]) -> Bool {
        guard let (d, sea) = nearest(lat: lat, lon: lon, in: tiles) else { return false }
        return d <= (sea ? 600 : 100) + min(100, max(0, accuracy))
    }

    /// Distance in metres to the nearest place line, and whether the spot is on its sea side.
    static func nearest(lat: Double, lon: Double, in tiles: [FloodTile]) -> (Double, Bool)? {
        let kx = 111_320 * cos(lat * .pi / 180), ky = 111_320.0
        var best = Double.infinity, off = 0.0, sea = false
        for tile in tiles {
            for l in tile.lines where l.count >= 2 {
                var ax = (l[0].lon - lon) * kx, ay = (l[0].lat - lat) * ky
                for p in l.dropFirst() {
                    let bx = (p.lon - lon) * kx, by = (p.lat - lat) * ky, dx = bx - ax, dy = by - ay
                    let n = max(hypot(dx, dy), 1e-9)
                    let f = max(0, min(1, -(ax * dx + ay * dy) / (n * n)))
                    let d = hypot(ax + f * dx, ay + f * dy), side = (dy * ax - dx * ay) / n   // side > 0 = left of the line = the sea
                    // At a corner two pieces are equally near: the one the spot is more squarely beside says which side it's on.
                    if d < best - 0.5 || (d < best + 0.5 && abs(side) > off) { best = min(best, d); off = abs(side); sea = side > 0 }
                    ax = bx; ay = by
                }
            }
        }
        return best.isFinite ? (best, sea) : nil
    }

    /// Spots to watch with the phone's location: points about every `spacing` metres along every place line.
    /// The app watches the nearest ones (Apple allows 20 areas per app).
    public static func watchSpots(in tiles: [FloodTile], spacing: Double = 800) -> [(lat: Double, lon: Double)] {
        var out: [(lat: Double, lon: Double)] = []
        for tile in tiles {
            for l in tile.lines where !l.isEmpty {
                var run = spacing   // first point of every line
                var prev = l[0]
                for p in l {
                    let k = 111_320 * cos(p.lat * .pi / 180)
                    run += hypot((p.lon - prev.lon) * k, (p.lat - prev.lat) * 111_320)
                    if run >= spacing { out.append(p); run = 0 }
                    prev = p
                }
            }
        }
        return out
    }

    /// The nearest `count` spots to a position, nearest first, with their distances in metres.
    public static func nearest(_ count: Int, of spots: [(lat: Double, lon: Double)], to lat: Double, _ lon: Double) -> [(lat: Double, lon: Double, metres: Double)] {
        let k = 111_320 * cos(lat * .pi / 180)
        return spots.map { ($0.lat, $0.lon, hypot(($0.lon - lon) * k, ($0.lat - lat) * 111_320)) }
            .sorted { $0.2 < $1.2 }.prefix(count).map { (lat: $0.0, lon: $0.1, metres: $0.2) }
    }
}

/// The tide at any spot: Met Office sea level every 15 minutes at the nearest sea cell (same Copernicus service as the forecast).
/// Only a spot rounded to about 1.5km is ever sent.
public struct FloodTideClient: Sendable {
    public init() {}

    private func level(lat: Double, lon: Double, at t: Date) async -> Double? {
        let n = 4096.0 * 256, X = (lon + 180) / 360 * n, Y = (1 - asinh(tan(lat * .pi / 180)) / .pi) / 2 * n
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        let url = "https://wmts.marine.copernicus.eu/teroWmts?SERVICE=WMTS&VERSION=1.0.0&REQUEST=GetFeatureInfo&LAYER=NWSHELF_ANALYSISFORECAST_PHY_004_013/cmems_mod_nws_phy-ssh_anfc_1.5km-2D_PT15M-i_202511/zos&STYLE=&TILEMATRIXSET=EPSG:3857&TILEMATRIX=12"
            + "&TILEROW=\(Int(Y / 256))&TILECOL=\(Int(X / 256))&I=\(Int(X.truncatingRemainder(dividingBy: 256)))&J=\(Int(Y.truncatingRemainder(dividingBy: 256)))&INFOFORMAT=application/json&TIME=\(f.string(from: t))"
        guard let u = URL(string: url), let (data, _) = try? await URLSession.shared.data(from: u),
              let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let feats = j["features"] as? [[String: Any]], let props = feats.first?["properties"] as? [String: Any],
              let v = props["value"] as? Double, v.isFinite else { return nil }
        return v
    }

    /// The nearest model sea cell to a spot (the spot is rounded to about 1.5km, then searched outwards in rings).
    private func seaCell(lat: Double, lon: Double, at t: Date) async -> (lat: Double, lon: Double)? {
        let dy = 0.0135, dx = 0.0303, la = (lat / dy).rounded() * dy, lo = (lon / dx).rounded() * dx
        for ring in 0...3 {
            var c: [(Double, Double, Int)] = []
            for i in -ring...ring { for j in -ring...ring where max(abs(i), abs(j)) == ring { c.append((la + Double(i) * dy, lo + Double(j) * dx, i * i + j * j)) } }
            for p in c.sorted(by: { $0.2 < $1.2 }) where await level(lat: p.0, lon: p.1, at: t) != nil { return (p.0, p.1) }
        }
        return nil
    }

    /// Is the tide rising there right now? nil when it can't be reached (no signal).
    public func rising(lat: Double, lon: Double, now: Date = Date()) async -> Bool? {
        let q: TimeInterval = 900, t0 = Date(timeIntervalSince1970: (now.timeIntervalSince1970 / q).rounded() * q)
        guard let cell = await seaCell(lat: lat, lon: lon, at: t0) else { return nil }
        async let a = level(lat: cell.lat, lon: cell.lon, at: t0.addingTimeInterval(-q))
        async let b = level(lat: cell.lat, lon: cell.lon, at: t0)
        async let d = level(lat: cell.lat, lon: cell.lon, at: t0.addingTimeInterval(q))
        guard let a = await a, let b = await b, let d = await d else { return nil }
        return FloodTideMath.rising(before: a, now: b, after: d, fraction: now.timeIntervalSince(t0) / q)
    }

    /// The next high water there within `hours` of `now` (when the danger passes). nil if not found or no signal.
    public func nextHighWater(lat: Double, lon: Double, now: Date = Date(), hours: Int = 8) async -> Date? {
        let q: TimeInterval = 900, t0 = Date(timeIntervalSince1970: floor(now.timeIntervalSince1970 / q) * q)
        guard let cell = await seaCell(lat: lat, lon: lon, at: t0) else { return nil }
        let levels = await withTaskGroup(of: (Int, Double?).self) { g -> [Double?] in
            for k in 0...(hours * 4) { g.addTask { (k, await self.level(lat: cell.lat, lon: cell.lon, at: t0.addingTimeInterval(Double(k) * q))) } }
            var out = [Double?](repeating: nil, count: hours * 4 + 1)
            for await (k, v) in g { out[k] = v }
            return out
        }
        return FloodTideMath.firstLow(levels.map { $0.map { -$0 } }, start: t0, step: q)   // a high is a low upside down
    }

    /// When the tide there next turns to rise (the next low water), within `hours`, to time an alert. nil if not found.
    public func nextLowWater(lat: Double, lon: Double, now: Date = Date(), hours: Int = 7) async -> Date? {
        let q: TimeInterval = 900, t0 = Date(timeIntervalSince1970: floor(now.timeIntervalSince1970 / q) * q)
        guard let cell = await seaCell(lat: lat, lon: lon, at: t0) else { return nil }
        var levels: [Double?] = []
        for k in 0...(hours * 4) { levels.append(await level(lat: cell.lat, lon: cell.lon, at: t0.addingTimeInterval(Double(k) * q))) }
        return FloodTideMath.firstLow(levels.map { $0 }, start: t0, step: q)
    }
}

public enum FloodTideMath {
    /// Which way the sea level is going at `fraction` (−0.5…0.5) past the middle reading, from a curve through three readings
    /// 15 minutes apart (so low water isn't rounded to 15 minutes). Rising = between low water and high water.
    public static func rising(before a: Double, now b: Double, after d: Double, fraction: Double) -> Bool {
        (d - a) / 2 + fraction * (a - 2 * b + d) > 0
    }

    /// The first low (a reading lower than both neighbours) in evenly spaced levels.
    public static func firstLow(_ levels: [Double?], start: Date, step: TimeInterval) -> Date? {
        guard levels.count >= 3 else { return nil }
        for i in 1..<(levels.count - 1) {
            if let a = levels[i - 1], let b = levels[i], let c = levels[i + 1], b <= a, b < c {
                let bend = a - 2 * b + c, x = bend != 0 ? (a - c) / (2 * bend) : 0
                return start.addingTimeInterval((Double(i) + x) * step)
            }
        }
        return nil
    }
}
