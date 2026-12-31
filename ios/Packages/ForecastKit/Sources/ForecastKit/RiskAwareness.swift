import Foundation

// Risk Awareness and the Sea State Overview, ported from the web app (app.js v=199: planAt, mergeWarn, elOf, fewestWarn,
// collisions, isWindOverTide, ripRisk, seaOverview). Every rule and every word must match the analysis rulebook
// (https://claude.ai/artifact/9vvUapbCqVqFcqgeD36rx8, "Live rule (William, 24 Dec 2026)" under each activity); if code and
// rulebook disagree, the rulebook wins. The app never recommends doing or not doing something: it lists warnings.
//
// Not ported: tide race lines (paddleboarding, kayaking and dinghy sailing at a race). Portland, the only race so far,
// offers diving only, so no beach in the app can show them yet. Boating was removed everywhere (William, 24 Dec 2026).

private let hour: TimeInterval = 3600

/// The activities in Risk Awareness, in the web app's order (Surfing last).
public enum Activity: String, CaseIterable, Sendable, Identifiable {
    case swim, sup, kayak, sail, dive, walk, fish, surf
    public var id: String { rawValue }
    public var name: String {
        switch self {
        case .swim: "Swimming"
        case .sup: "Paddleboarding"
        case .kayak: "Kayaking"
        case .sail: "Dinghy sailing"
        case .dive: "Diving"
        case .walk: "Walking"
        case .fish: "Fishing"
        case .surf: "Surfing"
        }
    }
    /// In the water or on it: the lines carried over from swimming (long period, thunder, UV, dark, collisions as an i).
    var inWater: Bool { self != .walk && self != .fish }
}

/// One reason at an hour. level 0 = gentle, 1 = warning, 2 = serious warning; -1 = a note (not shown in Risk Awareness).
/// info: 0 = a warning if level ≥ 1; 1 = strong but not dangerous in itself (an i, not counted); 2 = an i even at level 0.
public struct RiskReason: Sendable, Equatable {
    public let level: Int
    public let text: String
    public let info: Int
}

/// What the card shows: merged warnings (one per element, most serious first) and the i lines.
public struct RiskCard: Sendable, Equatable {
    public struct Line: Sendable, Equatable { public let level: Int; public let text: String }
    public let warnings: [Line]
    public let info: [String]
}

/// The daylight stretch with the fewest warnings on the day shown.
public struct OptimumWindow: Sendable, Equatable {
    public let start: Date
    /// The last hour in the stretch; the window runs to an hour after it.
    public let lastHour: Date
    public let warnings: Int
}

public extension Forecast {
    /// The activity tabs for this beach: its own list (Portland: Diving) plus Walking and Fishing, else all of them.
    var activities: [Activity] {
        guard let a = acts else { return Activity.allCases }
        var out = a.compactMap(Activity.init(rawValue:)).filter { $0 != .walk && $0 != .fish }
        out += [.walk, .fish]
        return out
    }

    /// Surfing: only official surf beaches get surf reports, and there are none yet, so the tab shows this line instead.
    var surfLine: String { notSurf ?? "\(name) is not a recognised surf beach." }

    private var hasBigTide: Bool { bigTide ?? (levelDatum == "chart datum") }

    /// Cross-shore wind's angle off the beach's facing: 0 = straight onshore, 180 = straight offshore.
    private func windOff(_ from: Double) -> Double { abs(((from - facesDeg + 540).truncatingRemainder(dividingBy: 360)) - 180) }

    private func rel(_ from: Double) -> String {
        let off = windOff(from)
        return off <= 50 ? "onshore" : off >= 112 ? "offshore" : "cross-shore"
    }

    /// Wind over tide (web isWindOverTide): along-shore wind of 8kn or more against a stream at 40% or more of its top speed.
    func isWindOverTide(_ h: HourlyConditions, _ s: StreamState?) -> Bool {
        guard let kmh = h.windKmh, let from = h.windFromDeg, let s else { return false }
        let wx = cos((from - (facesDeg - 90)) * .pi / 180) * kmh / 1.852, sx = s.towardsLeft ? -s.strength : s.strength
        return wx * sx < 0 && abs(wx) >= 8 && abs(sx) >= 0.4
    }

    /// Two of wind, swell and stream running into each other, within 45° of head-on (web collisions).
    func collisions(_ h: HourlyConditions, _ s: StreamState?) -> [(String, String, String)] {
        guard let kmh = h.windKmh, let from = h.windFromDeg else { return [] }
        func apart(_ a: Double, _ b: Double) -> Double { abs(((((a - b).truncatingRemainder(dividingBy: 360)) + 540).truncatingRemainder(dividingBy: 360)) - 180) }
        let w = kmh.rounded(), wTo = (from + 180).truncatingRemainder(dividingBy: 360), x = h.waveMaxM ?? 0
        let sTo = s.map { (facesDeg - 90 + ($0.towardsLeft ? 0 : 180) + 360).truncatingRemainder(dividingBy: 360) }
        let swTo = h.waveFromDeg.map { ($0 + 180).truncatingRemainder(dividingBy: 360) }
        let kn = Units.knotsValue(fromKmh: w)
        var out: [(String, String, String)] = []
        if let s, let sTo, s.strength >= 0.5, w >= 20, apart(wTo, sTo) >= 135 {
            out.append(("wind", "stream", "Wind against tide: \(kn)kn wind blowing into the stream running \(streamDirection(s)) piles up a short, steep, breaking sea"))
        }
        if let s, let sTo, let swTo, s.strength >= 0.5, x >= 1, apart(swTo, sTo) >= 135 {
            out.append(("swell", "stream", "Swell against tide: waves up to \(Units.waves(x)) running into the stream stand up steep and break"))
        }
        if let swTo, w >= 29, x >= 1, apart(wTo, swTo) >= 135 {
            out.append(("wind", "swell", "Wind against swell: a \(kn)kn wind blowing into waves up to \(Units.waves(x)) makes them steep and dumping"))
        }
        return out
    }

    /// Rip currents on beaches that get them (web ripRisk; draft thresholds).
    func ripRisk(_ h: HourlyConditions) -> String? {
        guard rip == true, let x = h.waveMaxM else { return nil }
        return x >= 1 ? "likely" : x >= 0.6 && (h.wavePeriodS ?? 0) >= 8 ? "possible" : nil
    }

    /// Every reason for one activity at a moment (web planAt). nil without a wind forecast.
    /// `water` is the water quality line for this moment (WaterQuality.risk), the same for every activity.
    func riskReasons(_ a: Activity, at date: Date, water: String? = nil) -> [RiskReason]? {
        guard let h = conditions(at: date), let kKmh = h.windKmh else { return nil }
        let gKmh = h.gustKmh ?? kKmh, from = h.windFromDeg ?? 0, rel = rel(from)
        let st = stream(at: date), sk = st?.speedKmh, sdir = st.map(streamDirection) ?? ""
        let x = h.waveMaxM
        var P: [RiskReason] = []
        func add(_ lv: Int, _ t: String, _ pw: Int = 0) { P.append(RiskReason(level: lv, text: t, info: pw)) }
        func i(_ t: String) { add(0, t, 2) }
        let wvt = isWindOverTide(h, st)
        let hits = a.inWater ? collisions(h, st) : []
        let stg = st == nil ? nil : streamStage(at: date)
        let S: String? = sk == nil ? nil : stg == .slack ? "slack water" : "stream \(sdir), \(stg?.words ?? "")"
        let cap = { (t: String) -> String in t.prefix(1).uppercased() + t.dropFirst() }
        let F = Units.beaufort(fromKmh: kKmh), Rel = cap(rel)
        let gn = Units.knotsValue(fromKmh: gKmh)
        let running = S != nil && stg != .slack && (sk ?? 0) >= 0.93   // about half a knot: strong enough to carry you
        let xr = x.map { ($0 * 10).rounded() / 10 }   // compare what people see (1.04 shows as 1.0m, so it's "up to 1m")

        // Waves: the same heights for swimming, paddleboarding, kayaking and dinghy sailing, each in its own words.
        if let x, let xr, [.swim, .sup, .kayak, .sail].contains(a) {
            if xr <= 1.0 {
                i("Waves up to \(Units.waves(x)): \(Self.bodyHigh(x))" + (x >= 0.5 ? ". Be careful getting in and out: if the waves break on a steep bank there's a risk of getting knocked over" : ""))
            } else {
                let how: String
                switch a {
                case .sup: how = "hard to stay standing, and the board can hit you in the shallows"
                case .kayak: how = "a risk of capsizing, especially getting in and out through the breaking waves"
                case .sail: how = "harder to keep the boat flat, launch, land and recover after a capsize"
                default: how = "a risk of being knocked over, hard getting in and out"
                }
                add(xr > 1.8 ? 2 : 1, "Waves up to \(Units.waves(x)): \(how)" + (xr > 1.8 ? ", and stronger rip currents" : ""))
            }
        }
        if a.inWater {
            if x != nil, let p = h.wavePeriodS, p >= 12 { i("Long gaps between waves (\(Int(p.rounded()))s): powerful, with bigger sets after a calm spell") }
            if let c = h.weatherCode, c >= 95 { add(2, "Thunderstorms: lightning is dangerous in and near the water") }
            if let uv = h.uv, uv >= 6 { i("Strong sun, UV \(Int(uv.rounded())): skin burns quickly") }
        }

        switch a {
        case .swim:
            if rel == "offshore" {
                if F >= 7 { add(1, "Strong offshore wind, F\(F): flat by the beach, rough further out") }
                else if F >= 5 { i("Offshore wind, F\(F): flat by the beach, rougher further out") }
            } else if F >= 5 { add(1, "\(Rel) wind, F\(F): rough and choppy, with waves breaking over your face") }
            else if F == 4 { i("\(Rel) wind, F\(F): choppy") }
            if let x, x >= 1.2 { add(x < 1.5 ? 1 : x < 2.2 ? 1 : 2, "Waves up to \(Units.waves(x)): a rough sea to swim in") }
            if running, let S { i("\(cap(S)): it will carry you along the beach") }
        case .sup:
            if rel == "offshore" {
                if F >= 2 { add(2, "Offshore wind, F\(F): it blows you out to sea and is hard to paddle back against") }
                else if F == 1 { i("Offshore wind, F1: it pushes you away from the beach") }
            } else if rel == "onshore" {
                if F >= 4 { add(1, "Onshore wind, F\(F): choppy and hard work") } else if F == 3 { i("Onshore wind, F3: choppy") }
            } else {
                if F >= 4 { add(1, "Cross-shore wind, F\(F): it pushes you quickly along the beach") } else if F == 3 { i("Cross-shore wind, F3: it pushes you along the beach") }
            }
            if let g = h.gustKmh, Units.beaufort(fromKmh: g) >= 5 { add(1, "Gusts to \(gn)kn can knock you off balance") }
            if running { i("The stream is running \(sdir): it will carry you along the beach, and it's harder to paddle back against") }
        case .kayak:
            if rel == "offshore" {
                if F >= 3 { add(2, "Offshore wind, F\(F): it blows you out to sea and gets stronger further out") }
                else if F == 2 { i("Offshore wind, F2: it pushes you away from the beach") }
            } else if rel == "onshore" {
                if F >= 4 { add(1, "Onshore wind, F\(F): rough and tiring") } else if F == 3 { i("Onshore wind, F3: choppy") }
            } else {
                if F >= 4 { add(1, "Cross-shore wind, F\(F): rough and tiring, and it pushes you along the beach") } else if F == 3 { i("Cross-shore wind, F3: it pushes you along the beach") }
            }
            if let g = h.gustKmh, Units.beaufort(fromKmh: g) >= 6 { add(1, "Gusts to \(gn)kn") }
            if running { i("The stream is running \(sdir): it will carry you along the beach, and it's harder to paddle back against") }
        case .surf:
            if let x, let xr {
                if xr > 1.8 { add(2, "Waves up to \(Units.waves(x)): overhead, powerful waves and stronger rip currents") }
                else { i("Waves up to \(Units.waves(x)): " + Self.bodyHigh(x)) }
            }
            if rel == "offshore" {
                if F >= 4 { add(1, "Offshore wind, F\(F): hard to paddle into waves, and it blows you out") }
                else if F == 3 { i("Offshore wind, F3: cleaner waves, and it pushes you away from the beach") }
            } else if rel == "onshore" {
                if F >= 6 { add(1, "Onshore wind, F\(F): strong wind and very rough waves") } else if F >= 3 { i("Onshore wind, F\(F): messy waves") }
            } else {
                if F >= 6 { add(1, "Cross-shore wind, F\(F): strong wind, and it pushes you along the beach") } else if F >= 3 { i("Cross-shore wind, F\(F): bumpy, uneven waves") }
            }
            if running, let S { i("\(cap(S)): it will carry you along the beach") }
        case .sail:
            if F <= 1 { i("Very light wind: you may drift with the stream") }
            else if rel == "offshore" {
                if F >= 4 { add(2, "Offshore wind, F\(F): stronger further out, and a capsized boat drifts out to sea") }
                else if F == 3 { i("Offshore wind, F3: it pushes you away from the beach") }
            } else if rel == "onshore" {
                if F >= 5 { add(1, "Onshore wind, F\(F): powerful and tiring, and it pushes you onto the beach") } else if F == 4 { i("Onshore wind, F4: a fresh breeze") }
            } else {
                if F >= 5 { add(1, "Cross-shore wind, F\(F): powerful and tiring") } else if F == 4 { i("Cross-shore wind, F4: a fresh breeze") }
            }
            if let g = h.gustKmh, Units.beaufort(fromKmh: g) >= 6 { add(1, "Gusts to \(gn)kn: sudden gusts can capsize you") }
            if running { i("The stream is running \(sdir): it will carry you along the beach, and it's harder to sail back against") }
        case .dive:
            if let x, let xr {
                if xr > 1.0 { add(xr > 1.8 ? 2 : 1, "Waves up to \(Units.waves(x)): strong surge underwater, and a risk of being knocked over getting in and out" + (xr > 1.8 ? ", and stronger rip currents" : "")) }
                else if xr >= 0.5 { i("Waves up to \(Units.waves(x)): surge underwater, and it stirs up the bottom") }
            }
            if rel == "onshore" {
                if F >= 4 { add(1, "Onshore wind, F\(F): rough on the surface, and hard to get in and out") } else if F == 3 { i("Onshore wind, F3: choppy getting in and out") }
            } else {
                if F >= 5 { add(1, "\(Rel) wind, F\(F): a rough surface to come up to" + (rel == "offshore" ? ", and it pushes you out to sea on the surface" : "")) }
                else if F == 4 { i("\(Rel) wind, F4: choppy on the surface") }
            }
            if running, let stg, let sk {
                if stg == .maxSpeed || sk >= 1.85 { add(2, "The stream is running \(sdir), \(stg.words): too strong for most divers to swim against") }
                else { i("The stream is running \(sdir): you'll drift with it") }
            }
            add(-1, "Underwater visibility isn't forecast")
        case .walk, .fish:
            if a == .fish {
                if F >= 6 { add(1, "Wind, F\(F): hard to cast and to keep your footing") } else if F == 5 { i("Wind, F5: hard to cast") }
            } else {
                if F >= 7 { add(1, "Wind, F\(F): strong enough to push you off balance") } else if F == 6 { i("Wind, F6: blustery, with sand and spray blowing about") }
            }
            if let x, let xr {
                if xr > 1.0 { add(1, "Waves up to \(Units.waves(x)): waves can surge up the beach or wash over low rocks and ledges") }
                else if a == .fish, xr >= 0.5 { i("Waves up to \(Units.waves(x)): waves running up the beach") }
                if xr > 1.0, let p = h.wavePeriodS, p >= 12 { add(1, "Now and then a wave can run much further up the beach, without warning") }
            }
            if hasBigTide, let td = tide(at: date), td.rising {
                i("Tide rising, high at \(Units.clock(td.next.t, in: zone)): rocks, sandbars and paths under cliffs can be cut off well before high water")
            }
            if let c = h.airC, c >= 32 { add(1, "Very hot, \(Int(c.rounded()))°C: little shade on a beach") }
            else if let c = h.airC, c >= 28 { i("Hot, \(Int(c.rounded()))°C: little shade on a beach") }
            if let uv = h.uv, uv >= 6 { i("Strong sun, UV \(Int(uv.rounded())): skin burns quickly") }
            if let c = h.weatherCode, c >= 95 { add(2, a == .fish ? "Thunderstorms: a long rod on an open beach or rocks attracts lightning" : "Thunderstorms: lightning on an open beach or headland") }
        }

        // The stream against the wind or the swell is an i in the water; wind against swell isn't shown.
        for hit in hits {
            if a.inWater, hit.0 == "wind", hit.1 == "swell" { continue }
            if a.inWater, hit.1 == "stream" { i(hit.0 == "wind" ? "Wind against the stream: a short, steep, choppy sea" : "Swell against the stream: steeper waves") }
            else { add(2, hit.2) }
        }
        if wvt, a.inWater, !hits.contains(where: { $0.0 == "wind" && $0.1 == "stream" }) { i("Wind against the stream: a short, steep, choppy sea") }
        if let km = h.visibilityKm {
            if km < 1 { add(2, "Fog: you can't see or be seen") }
            else if km < 2 { i("Poor visibility, \(String(format: "%.1f", km))km") }
        }
        if let rr = ripRisk(h), a != .sail, a != .walk, a != .fish { add(rr == "likely" && a == .swim ? 2 : 1, "Rip currents \(rr) with this swell") }
        if h.isDay == 0 { add(1, a.inWater ? "It's dark: you're hard to see, and it's hard to find your way back" : "It's dark") }
        // Cold water: under 10°C a warning; 10-15°C an i (true all winter). Divers get what divers usually wear (a fact, not advice).
        if let sea = h.waterC, sea < 15, a != .walk {
            let what = a == .dive ? Self.diveWear(sea) : a.inWater
                ? "without a wetsuit, cold water shock hits in the first minute, and arms and legs can weaken within 10 minutes (depending on the individual)"
                : "cold water shock if you go in"
            add(1, "Cold water, \(Int(sea.rounded()))°C: \(what)", sea >= 10 ? 1 : 0)
        } else if a == .dive, let sea = h.waterC { add(-1, "Water \(Int(sea.rounded()))°C: \(Self.diveWear(sea))") }
        if let water { add(1, water) }   // water quality, the same line for every activity (William, 24 Dec 2026)
        return P
    }

    /// Wave height against an adult's body, one scale everywhere, from the Swell badge's largest figure in feet (web bodyWord).
    internal static func waveFt(_ x: Double) -> Int { Int(Units.waves(x).dropLast(2)) ?? 1 }
    internal static func bodyWord(_ x: Double) -> String {
        let n = waveFt(x), w = ["", "ankle-high", "knee-high", "waist-high", "chest-high", "shoulder-high", "head-high"]
        return n < w.count ? w[n] : n < 10 ? "overhead" : "well overhead"
    }
    internal static func bodyHigh(_ x: Double) -> String { waveFt(x) == 1 ? "ankle-high at most" : waveFt(x) > 6 ? bodyWord(x) : "about " + bodyWord(x) }

    internal static func diveWear(_ c: Double) -> String {
        c < 10 ? "divers usually wear a drysuit with hood and gloves"
            : c < 15 ? "divers usually wear a drysuit, or a 7mm semi-dry with hood, gloves and boots"
            : c < 20 ? "divers usually wear a 5 to 7mm wetsuit with a hood"
            : c < 25 ? "divers usually wear a 3 to 5mm wetsuit" : "divers usually wear a 3mm wetsuit or a shorty"
    }

    /// The card at a moment: warnings merged to one per element (William, 21 Dec: never more than one warning per element),
    /// the most serious first, then the i lines for elements without a warning. nil without a forecast.
    func riskCard(_ a: Activity, at date: Date, water: String? = nil) -> RiskCard? {
        riskReasons(a, at: date, water: water).map(Self.merge)
    }

    internal static func element(_ t: String) -> [String] {
        func starts(_ p: String...) -> Bool { p.contains { t.hasPrefix($0) } }
        if starts("Sewage", "Swimming advisory", "Water quality") { return ["clean"] }
        if starts("Wind against tide", "Wind over tide", "Wind against the stream") { return ["wind", "stream"] }
        if starts("Swell against tide", "Swell against the stream", "Waves running against") { return ["waves", "stream"] }
        if starts("Wind against swell") { return ["wind", "waves"] }
        if starts("Long gaps between waves", "Now and then a wave") { return ["period"] }
        if t.contains(" Race ") { return ["stream"] }
        if starts("Waves", "Small waves", "Big waves", "Flat", "Entry and exit", "Sneaker") || t.range(of: #"^\d+s period"#, options: .regularExpression) != nil { return ["waves"] }
        if starts("Stream", "The stream", "Slack", "Near slack") { return ["stream"] }
        if starts("Fog", "Poor visibility") { return ["vis"] }
        if starts("It's dark") { return ["dark"] }
        if starts("Cold water", "Water ") { return ["water"] }
        if starts("Rip") { return ["rip"] }
        if starts("Tide ") { return ["tide"] }
        if starts("Hot", "Very hot") { return ["heat"] }
        if starts("UV", "Strong sun") { return ["uv"] }
        if starts("Thunder") { return ["thunder"] }
        return ["wind"]
    }

    /// web mergeWarn: elements linked by a collision share one line led by the collision; otherwise one line per element,
    /// led by its main fact, with the other reasons' details joined on with semicolons.
    internal static func merge(_ P: [RiskReason]) -> RiskCard {
        struct W { let lv: Int; let t: String; let pw: Bool; let gi: Bool; let i: Int; let el: [String] }
        let all = P.enumerated().map { W(lv: $1.level, t: $1.text, pw: $1.info != 0, gi: $1.info == 2, i: $0, el: element($1.text)) }
        let ws = all.filter { $0.lv >= 1 && !$0.pw }
        var up: [String: String] = [:]
        func find(_ e: String) -> String {
            if up[e] == nil { up[e] = e }
            if up[e] == e { return e }
            let r = find(up[e]!); up[e] = r; return r
        }
        for w in ws { for e in w.el.dropFirst() { up[find(e)] = find(w.el[0]) } }
        var order: [String] = [], groups: [String: [W]] = [:]
        for w in ws { let g = find(w.el[0]); if groups[g] == nil { order.append(g); groups[g] = [] }; groups[g]!.append(w) }
        func headOf(_ t: String) -> (String, String?) {
            guard let r = t.range(of: ": ") else { return (t, nil) }
            return (String(t[..<r.lowerBound]), String(t[r.upperBound...]))
        }
        func lc(_ t: String) -> String { t.prefix(1).lowercased() + t.dropFirst() }
        typealias Out = (lv: Int, text: String, i: Int, el: Set<String>)
        let out: [Out] = order.map { key in
            let g = groups[key]!
            let lead = g.filter { $0.el.count > 1 }.sorted { $0.lv != $1.lv ? $0.lv > $1.lv : $0.i < $1.i }.first
                ?? g.filter { $0.t.hasPrefix("Waves up to") }.sorted {
                    let a = headOf($0.t).0.count, b = headOf($1.t).0.count
                    return a != b ? a > b : $0.lv != $1.lv ? $0.lv > $1.lv : $0.i < $1.i }.first
                ?? g.first { headOf($0.t).0.range(of: #"wind,? \d"#, options: [.regularExpression, .caseInsensitive]) != nil }
                ?? g.sorted { $0.lv != $1.lv ? $0.lv > $1.lv : $0.i < $1.i }.first!
            let (head, d0) = headOf(lead.t), wave = head.hasPrefix("Waves up to")
            var ds = d0.map { [$0] } ?? []
            for w in g where w.i != lead.i {
                let (h, d) = headOf(w.t)
                let x = d != nil && (h == head || lead.el.count > 1 || (wave && h.hasPrefix("Waves up to"))) ? d! : lc(w.t)
                if !ds.contains(x) { ds.append(x) }
            }
            return (g.map(\.lv).max()!, ds.isEmpty ? head : "\(head): \(ds.joined(separator: "; "))", g.map(\.i).min()!, Set(g.flatMap(\.el)))
        }.sorted { $0.lv != $1.lv ? $0.lv > $1.lv : $0.i < $1.i }
        let used = out.reduce(into: Set<String>()) { $0.formUnion($1.el) }
        return RiskCard(warnings: out.map { .init(level: $0.lv, text: $0.text) },
                        info: all.filter { ($0.lv >= 1 || $0.gi) && $0.pw && !$0.el.contains(where: used.contains) }.map(\.t))
    }

    /// The daylight stretch with the fewest warnings on the day shown, from the hour before now (web fewestWarn);
    /// the longest run wins a tie. Only ever the lowest compared with the rest of that day, so it can still carry warnings.
    func optimumWindow(_ a: Activity, on date: Date, now: Date = Date()) -> OptimumWindow? {
        let day = dayKey(date)
        var best: OptimumWindow? = nil, run: OptimumWindow? = nil
        for h in hours where dayKey(h.t) == day && h.isDay == 1 && h.t >= now.addingTimeInterval(-hour) {
            guard let c = riskCard(a, at: h.t) else { run = nil; continue }
            let n = c.warnings.count
            if let r = run, n == r.warnings, h.t.timeIntervalSince(r.lastHour) <= hour { run = OptimumWindow(start: r.start, lastHour: h.t, warnings: n) }
            else { run = OptimumWindow(start: h.t, lastHour: h.t, warnings: n) }
            let r = run!
            if best == nil || r.warnings < best!.warnings
                || (r.warnings == best!.warnings && r.lastHour.timeIntervalSince(r.start) > best!.lastHour.timeIntervalSince(best!.start)) { best = r }
        }
        return best
    }

    /// "today", "tomorrow" or the weekday ("Monday") for the day shown, in the beach's time zone.
    func dayWord(_ date: Date, now: Date = Date()) -> String {
        if dayKey(date) == dayKey(now) { return "today" }
        if dayKey(date) == dayKey(now.addingTimeInterval(86400)) { return "tomorrow" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB"); f.timeZone = zone; f.dateFormat = "EEEE"
        return f.string(from: date)
    }

    /// "Optimum window today: the lowest risk of the day is 10:00 to 14:00, with no warnings" (web renderWarn wording).
    func optimumLine(_ a: Activity, on date: Date, now: Date = Date()) -> (title: String, text: String) {
        let dw = dayWord(date, now: now), title = "Optimum window \(dw == "today" || dw == "tomorrow" ? dw : "on " + dw):"
        guard let b = optimumWindow(a, on: date, now: now) else { return (title, "no daylight hours left") }
        let span = Units.clock(b.start, in: zone) + (b.lastHour > b.start ? " to " + Units.clock(b.lastHour.addingTimeInterval(hour), in: zone) : "")
        let n = b.warnings == 0 ? "no warnings" : "\(b.warnings) warning\(b.warnings > 1 ? "s" : "")"
        return (title, "the lowest risk \(dw == "today" ? "of the day" : "that day") is **\(span)**, with \(n)")
    }
}

// ---------- Sea State Overview (William, 24 Dec 2026; web seaOverview, v=201) ----------
// Under the map, above Risk Awareness: a headline on the tide, then short everyday sentences. No box, no labels,
// no numbers or times (the picture has those). Facts only, never advice.
public extension Forecast {
    /// How the wind or the swell meets the streams: against them, against them once they've picked up, or with them. Nil when across,
    /// too weak to count, at slack water or without streams.
    internal enum Meets: String { case against, soon, with }

    /// The swell and wind sentences, with how they work with the streams woven in (web seaWords, word for word). `off`: the wind's angle from
    /// straight onshore; `ft`: the Swell badge's largest figure; `p`: its period; `calm`: the hidden danger line already covers the offshore wind.
    /// Rough only from William's four causes (31 Dec 2026): short-period swell, onshore wind, wind or swell against the streams.
    internal static func seaWords(F: Int?, kn: Double, off: Double?, ft: Int?, p: Int?, power: Bool, w: Meets?, s: Meets?, calm: Bool = false) -> [String] {
        let names = ["calm", "light air", "light breeze", "gentle breeze", "moderate breeze", "fresh breeze", "strong breeze", "near gale", "gale", "strong gale", "storm", "violent storm", "hurricane force"]
        let body = ["", "ankle-high", "knee-high", "waist-high", "chest-high", "shoulder-high", "head-high"]
        let force = F ?? -1, size = ft ?? 0
        let onshore = off.map { $0 <= 50 } ?? false, offshore = off.map { $0 >= 112 } ?? false, close = p.map { $0 <= 9 } ?? false
        // What the swell makes of the sea: 2 rough, 1 choppy, 0 neither (long, high swell is lively or a big sea, never called calm).
        let sea = ft == nil ? 0 : s == .against ? (size >= 4 ? 2 : 1) : close && size >= 6 ? 2 : close && size >= 4 ? 1 : 0
        var out: [String] = []
        if let ft {
            let a = ft == 1 ? "ankle-high" : ft > 9 ? "huge" : ft > 6 ? "overhead" : body[ft]
            let S = (power ? "A powerful, " : ft == 1 || (ft > 6 && ft <= 9) ? "An " : "A ") + a + " swell"
            let how = sea == 2 ? "the sea's rough" : sea == 1 ? "the sea's choppy" : ft > 6 ? "it's a big sea" : ft > 3 ? "the sea's lively" : ""
            switch s {
            case .against: out.append("\(S) is coming the other way, so they push against each other and the sea turns \(sea == 2 ? "rough" : ft <= 2 && force <= 3 ? "a little choppy" : "choppy").")
            case .soon:
                out.append(sea > 0 ? "\(S) is coming the other way. The waves are close together, so \(how), and it'll get rougher as they push against each other."
                    : "\(S) is coming the other way, so they'll push against each other and the sea will turn \(ft >= 4 ? "rough" : "choppy").")
            case .with: out.append("\(S) is going the same way" + (sea > 0 ? ". The waves are close together, so \(how)" : how.isEmpty ? "" : ", and \(how)") + ".")
            case nil:
                let height = ft == 1 ? "only ankle-high" : ft > 9 ? "huge, well overhead" : ft > 6 ? "overhead" : body[ft]
                let gaps = sea > 0 ? (ft > 9 ? "," : "") + " and the waves are close together" : ""
                out.append("The swell is " + (power ? "powerful and " : "") + height + gaps + (how.isEmpty ? "" : ", so \(how)") + ".")
            }
        }
        guard let F else { return out }
        if F == 0 { out.append(ft == 1 ? "There's no wind, so the sea's flat and calm." : "There's no wind."); return out }
        var t = "There's " + (F == 1 ? "only light air" : F >= 12 ? "hurricane-force wind" : (F <= 3 ? "just a " : "a ") + names[F])
        if off != nil {
            let slant = onshore || offshore, already = s == .soon || w == .soon ? "already " : "", it = sea > 0 ? "it" : "the sea"
            t += ", blowing " + (onshore ? "onto the beach" : offshore ? "off the land" : "along the beach")
            // The wind makes the sea rough from F5, blowing onto the beach or against the streams. Along the beach it only makes it choppy.
            let own: String
            if onshore && F >= 5 { own = sea == 2 ? "even rougher" : "rough" }
            else if onshore && kn >= 10 { own = F > 3 ? "messy" : "a little messy" }
            else if offshore || F < 4 { own = "" }
            else if F >= 6 { own = "very choppy" }
            else { own = sea > 0 ? "" : F == 4 ? "a little choppy" : "choppy" }
            let further = offshore && F >= 4 ? (sea == 2 || F >= 6 ? "rougher" : "choppier") + " further out" : ""
            switch w {
            case .against:
                t += (slant ? " and" : "") + " against the streams" + (s == w ? " too" : "")
                if F >= 5 { t += sea == 2 ? ", which makes it even rougher" : ", so the sea turns rough" }
                else if s != w { t += sea > 0 ? ", so it's choppier still" : ", so the sea turns choppy" }
            case .soon:
                t += (slant ? " and" : "") + " against the streams" + (s == w ? " too" : "")
                if onshore && F >= 5 { t += ", so \(it)'s \(own), and will get worse as they pick up" }
                else if s == w {}
                else if sea == 2 { t += ", so it'll get rougher as they pick up" }
                else if F >= 5 { t += ", so the sea will turn rough as they pick up" }
                else { t += ", so the sea will \(F > 3 || sea > 0 ? "get choppier" : "turn choppy") as they pick up" }
            case .with:
                t += (slant ? " and" : ",") + " the same way as the streams"
                if !own.isEmpty { t += ". It \(already)makes \(it) \(own)" } else if !further.isEmpty && !calm { t += ". It makes \(it) \(further)" }
            case nil:
                if !own.isEmpty { t += onshore ? ", which \(already)makes \(it) \(own)" : ", so \(it)'s \(already)\(own)" }
                else if !further.isEmpty { t += calm ? "" : sea > 0 ? ", so it's \(further)" : size > 3 ? ", which tidies up the waves" : ", which flattens the sea by the beach, but it's \(further)" }
                else if F == 1 && ft == 1 { t += ", so the sea's flat and calm" }
                else if offshore && s == nil && sea == 0 && ft != nil && size <= 3 { t += ", so the sea's smooth by the beach" }
            }
        }
        out.append(t + ".")
        return out
    }

    /// Hidden danger (William, 31 Dec 2026; web hiddenDanger, word for word): the sea looks calm but is powerful. Up to three facts: offshore
    /// wind, long-period swell, and the stream at max speed on strong springs (`fast`). Nothing where the streams aren't known.
    internal static func hiddenDanger(F: Int?, off: Double?, ft: Int?, p: Int?, w: Meets?, s: Meets?, fast: Bool) -> [(key: String, text: String)] {
        let force = F ?? -1, size = ft ?? 0, period = p ?? 0
        let rough = (size >= 4 && s == .against) || (force >= 5 && (w == .against || (off.map { $0 <= 50 } ?? false)))
        var out: [(key: String, text: String)] = []
        if force >= 4, let off, off >= 112, ft != nil, size <= 3, w != .against, s != .against {
            out.append(("wind", "the wind off the land makes the sea look calm by the beach, but it blows boards and inflatables out to sea, where it's choppier."))
        }
        if period >= 12, size >= 2, size <= 6, !rough { out.append(("swell", "long gaps between the waves make this swell powerful. There can be a calm spell, then a set of bigger waves.")) }
        if fast { out.append(("stream", "the streams are around max speed, on strong springs. They're hard to see from the beach, but they'll carry you along it.")) }
        return out
    }

    /// One template for every beach and hour (web seaOverview; William, 30 Dec 2026): a bold headline on the tide (nil without tide
    /// data), then streams, swell in body heights, wind strength in Beaufort words and wind direction, with how they work together to
    /// make the sea what it is woven in. Nil without anything to say.
    func seaOverview(at date: Date) -> (headline: String?, text: String, danger: (title: String, text: String)?)? {
        var danger: (title: String, text: String)? = nil
        let h = conditions(at: date), st = streams != nil ? stream(at: date) : nil, g = st != nil ? streamStage(at: date) : nil
        var out: [String] = []
        let tide: String? = tide(at: date).map { td in
            !hasBigTide ? "There's hardly any tide here"
                : td.next.t.timeIntervalSince(date) < 40 * 60 ? "The tide's nearly \(td.rising ? "in" : "out")" : "The tide's \(td.rising ? "coming in" : "going out")"
        }
        if let st, let g {
            let d = streamDirection(st)
            switch g {
            case .slack: out.append("It's slack water, so the streams have almost stopped.")
            case .speedingUp: out.append("The streams are flowing \(d) and picking up.")
            case .maxSpeed: out.append("The streams are flowing \(d) at max speed.")
            case .slowingDown: out.append("The streams are flowing \(d) and slowing down.")
            }
        }
        if let h {
            let along = { (d: Double) -> Double in cos((d - (self.facesDeg - 90)) * .pi / 180) }
            let hits = st != nil ? collisions(h, st) : [], run = st.map { g != .slack && $0.strength >= 0.4 } ?? false
            // "soon": the stream is picking up and will be running by the middle of this run.
            var soon = false
            if let st, g == .speedingUp, !run, let a = streamStart(at: date) {
                soon = (stream(at: a.addingTimeInterval(st.slackAt.timeIntervalSince(a) / 2))?.strength ?? 0) >= 0.4
            }
            func meet(_ k: String, _ push: Double) -> Meets? {
                guard let st, g != .slack else { return nil }
                if hits.contains(where: { $0.0 == k && $0.1 == "stream" }) { return .against }
                let p = push * (st.towardsLeft ? -1 : 1)
                return p < 0 ? (run ? .against : soon ? .soon : nil) : p > 0 && run ? .with : nil
            }
            let kn = (h.windKmh ?? 0) / 1.852, wx = h.windFromDeg.map { along($0) * kn } ?? 0
            let sx = (h.waveMaxM ?? 0) >= 0.6 ? h.waveFromDeg.map(along) ?? 0 : 0
            let F = h.windKmh.map { Units.beaufort(fromKmh: $0) }, off = h.windKmh != nil ? h.windFromDeg.map { windOff($0) } : nil
            let ft = h.waveMaxM.map(Self.waveFt), p = h.wavePeriodS.map { Int($0.rounded()) }
            let w = meet("wind", abs(wx) >= 8 ? wx : 0), s = meet("swell", abs(sx) > 0.25 ? sx : 0)
            let fast = g == .maxSpeed && (coefficient(on: date) ?? 0) > 85 && (st?.speedKmh ?? 0) >= 0.93
            let hid = Self.hiddenDanger(F: F, off: off, ft: ft, p: p, w: w, s: s, fast: fast)
            out += Self.seaWords(F: F, kn: kn, off: off, ft: ft, p: p, power: (h.wavePeriodS ?? 0) >= 12 && (h.waveMaxM ?? 0) >= 0.5,
                                 w: w, s: s, calm: hid.contains { $0.key == "wind" })
            if !hid.isEmpty {
                var lines: [String] = hid.map(\.text)
                for i in lines.indices.dropFirst() { lines[i] = lines[i].prefix(1).uppercased() + String(lines[i].dropFirst()) }
                danger = (title: hid.count > 1 ? "Hidden dangers:" : "Hidden danger:", text: lines.joined(separator: " "))
            }
        }
        if tide == nil && out.isEmpty { return nil }
        let text: String = out.joined(separator: " ")
        return (headline: tide, text: text, danger: danger)
    }

    /// Eight-point name in words ("north-east"), as the web app's compassName.
    internal static func pointName(_ deg: Double) -> String {
        let p = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
        let d = (deg.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        return p[Int((d / 45).rounded()) % 8]
    }
}
