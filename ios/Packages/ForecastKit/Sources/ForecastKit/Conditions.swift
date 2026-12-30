import Foundation

// Reading the forecast at a moment. Ported from the web app (app.js: hourAt, tideAt, ruleStream, streamAt, coefOf wording).
// Every interpretation must match the Tidal Compass analysis rulebook; if code and rulebook disagree, the rulebook wins.

private let hour: TimeInterval = 3600

public struct TideState: Sendable, Equatable {
    public let rising: Bool
    /// The next high (when rising) or low (when falling).
    public let next: TideTurn
    /// How far the sea will rise or fall from now to the next turn, metres (nil without levels).
    public let toGoM: Double?
}

public struct StreamState: Sendable, Equatable {
    /// true = flowing to your left as you look out to sea (north at Deal).
    public let towardsLeft: Bool
    /// Share of the top speed, 0 to 1 (draw arrow size from this).
    public let strength: Double
    /// For arrow sizes and warning levels only. NEVER show a stream speed to people (William, 23 Dec 2026; rulebook P15):
    /// show `Forecast.streamStage(at:)` instead.
    public let speedKmh: Double
    /// Next slack water (the turn).
    public let slackAt: Date
}

public extension Forecast {
    /// The hour's conditions for a moment: the latest hour at or before it, within 2 hours.
    func conditions(at date: Date) -> HourlyConditions? {
        hours.last { $0.t <= date && date.timeIntervalSince($0.t) < 2 * hour }
    }

    /// Sea level at a moment, eased between hours.
    func level(at date: Date) -> Double? {
        let pts = hours.compactMap { h in h.levelM.map { (h.t, $0) } }
        guard let i = pts.firstIndex(where: { $0.0 >= date }), i > 0 else { return pts.first { $0.0 == date }?.1 }
        let (ta, a) = pts[i - 1], (tb, b) = pts[i]
        return a + (b - a) * date.timeIntervalSince(ta) / max(1, tb.timeIntervalSince(ta))
    }

    func tide(at date: Date) -> TideState? {
        guard let i = tides.firstIndex(where: { $0.t > date }), i > 0 else { return nil }
        let next = tides[i]
        let toGo = level(at: date).map { abs(next.heightM - $0) }
        return TideState(rising: next.type == .high, next: next, toGoM: toGo)
    }

    /// The tidal stream at a moment. Where the beach has a local rule (Deal), direction and turn times come from the rule
    /// and strength from the Met Office current when it agrees on direction; otherwise the Met Office current alone.
    func stream(at date: Date) -> StreamState? {
        guard let sides = streams else { return nil }
        let flow = hours.compactMap { h in h.streamMs.map { (h.t, $0) } }
        let inFlow = flow.count >= 2 && date >= flow.first!.0 && date <= flow.last!.0
        func modelAt() -> (Int, Double) {
            let i = max(1, flow.firstIndex { $0.0 >= date } ?? 1)
            let (ta, a) = flow[i - 1], (tb, b) = flow[i]
            return (i, a + (b - a) * date.timeIntervalSince(ta) / max(1, tb.timeIntervalSince(ta)))
        }
        func state(_ left: Bool, _ share: Double, _ turn: Date) -> StreamState {
            let s = min(1, max(0, share))
            return StreamState(towardsLeft: left, strength: s, speedKmh: s * sides.fullMs * 3.6, slackAt: turn)
        }
        if sides.rule == "deal" || sides.rule == "clock", let r = dealRule(at: date) {
            if inFlow {
                let (_, v) = modelAt()
                if (v > 0) == r.left { return state(r.left, abs(v) / sides.fullMs, r.turn) }
            }
            return state(r.left, r.share, r.turn)
        }
        if sides.rule != nil || !inFlow { return nil }
        let (i, v) = modelAt()
        var turn: Date? = nil, pv = v, pt = date
        for k in i..<flow.count where turn == nil {
            let (qt, qv) = flow[k]
            if pv * qv < 0 { turn = pt.addingTimeInterval(qt.timeIntervalSince(pt) * pv / (pv - qv)) }
            pv = qv; pt = qt
        }
        return state(v > 0, abs(v) / sides.fullMs, turn ?? date.addingTimeInterval(6 * hour))
    }

    /// William's Deal rule: north from HW−2h to HW+4h, then south until the next HW−2h.
    /// The turn south was HW+4h30 until 23 Dec 2026, when William settled on HW+4h (published sources average about HW+3h55).
    /// Builds for about 3h after slack, then eases for about 3h to the next slack.
    /// Hours after high water when Deal's stream turns south (William, 23 Dec 2026).
    static let dealTurnSouth = 4.0

    /// The same shape for beaches with their own clock (web ruleStream, 24 Dec 2026): `streams.clock` = [A, S], hours after high
    /// water when it turns to your left (A, negative = before HW) and to your right (S). Deal = [-2, 4].
    func dealRule(at date: Date) -> (left: Bool, share: Double, turn: Date)? {
        let own = streams?.rule == "clock" ? streams?.clock : nil
        let (a, south) = own.map { $0.count == 2 ? ($0[0], $0[1]) : (-2, Self.dealTurnSouth) } ?? (-2, Self.dealTurnSouth)
        var hw = tides.filter { $0.type == .high }.map(\.t)
        if own != nil, let first = hw.first { hw.insert(first.addingTimeInterval(-12.42 * hour), at: 0) }
        guard let i = hw.lastIndex(where: { $0.addingTimeInterval(a * hour) <= date }) else { return nil }
        let x = date.timeIntervalSince(hw[i]) / hour
        let cycle = i + 1 < hw.count ? hw[i + 1].timeIntervalSince(hw[i]) / hour : 12.42
        let end = cycle + a
        if x >= end { return nil }
        let v = x < south ? sin(.pi * (x - a) / (south - a)) : sin(.pi * (x - south) / (end - south))
        return (x < south, min(1, max(0, v)), hw[i].addingTimeInterval((x < south ? south : end) * hour))
    }

    /// Local calendar day key ("2026-12-21") for a moment, in the beach's time zone.
    func dayKey(_ date: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    func coefficient(on date: Date) -> Int? {
        let k = dayKey(date)
        return tidalCoefficient.first { $0.date == k }?.value
    }

    /// Water temperature: the day's COLDEST reading, never the average (William's rule).
    func coldestWater(on date: Date) -> Double? {
        let k = dayKey(date)
        return hours.filter { dayKey($0.t) == k }.compactMap(\.waterC).min()
    }

    /// The shown day's highs and lows in clock order, earliest first (like a tide table).
    func tides(on date: Date) -> [TideTurn] {
        let k = dayKey(date)
        return tides.filter { dayKey($0.t) == k }
    }

    /// The highs and lows of that day in clock order, at most two of each (web dayTurns).
    func dayTurns(on date: Date) -> [TideTurn] {
        var hi = 0, lo = 0
        return tides(on: date).filter { if $0.type == .high { hi += 1; return hi <= 2 }; lo += 1; return lo <= 2 }
    }

    /// Direction name for a stream state ("north", "south"...).
    func streamDirection(_ s: StreamState) -> String { s.towardsLeft ? (streams?.left ?? "") : (streams?.right ?? "") }
}

/// Tidal Intensity wording. Never say just "neaps" or "springs" (William, 18 Dec 2026).
public enum TidalIntensity {
    public static func phrase(_ coefficient: Int?) -> String? {
        guard let c = coefficient else { return nil }
        if c < 45 { return "weak neaps" }
        if c > 85 { return "strong springs" }
        return nil
    }

    /// 0...1 fill for the calm red gauge (no number shown).
    public static func gauge(_ coefficient: Int?) -> Double {
        guard let c = coefficient else { return 0 }
        return min(1, max(0, Double(c - 20) / 100))
    }
}

/// Why the sea may not match the forecast: one short note at the bottom of each element's pop-up
/// (William, 23 Dec 2026; rulebook principle P14). Wording identical to the web app.
public enum Caveat {
    public static let stream = "Tidal stream times are approximate and can vary by an hour or so either side, especially in strong wind."
    public static let wind = "The wind you feel may differ from the forecast. Cliffs, buildings and the shape of the land can block it, funnel it or make it swirl."
    public static let swell = "Waves come in sets of different sizes. They also change with the seabed beneath them, which varies along the beach and with the tide: a steep shelf makes waves break harder than a gentle slope."
    public static let slack = "Around slack water, the stream may turn earlier or later than shown."
    public static let tide = "High and low water times are predictions. Air pressure and wind can make them earlier or later, and the water higher or lower."
}

public extension Forecast {
    /// Streams note: the slack-water line first when slack is within 1.5h or the stream has turned in the last hour.
    func streamCaveat(at date: Date) -> String {
        guard let s = stream(at: date) else { return Caveat.stream }
        let before = stream(at: date.addingTimeInterval(-3600))
        let nearSlack = s.slackAt.timeIntervalSince(date) < 1.5 * 3600 || before == nil || before!.towardsLeft != s.towardsLeft
        return (nearSlack ? Caveat.slack + " " : "") + Caveat.stream
    }

    /// Tide note only where the tide is big enough to show times (not Llançà).
    var tideCaveat: String? { levelDatum == "chart datum" ? Caveat.tide : nil }
}

/// Where the stream is in its run between two slack waters (rulebook P15). Shown instead of any speed.
public enum StreamStage: Int, Sendable {
    case slack, speedingUp, maxSpeed, slowingDown

    public var words: String { ["slack water", "speeding up", "at max speed", "slowing down"][rawValue] }
}

public extension Forecast {
    /// When the current run began: the slack water before it (searched back in 10-minute steps, as the web app's streamStart).
    func streamStart(at date: Date) -> Date? {
        guard let s = stream(at: date) else { return nil }
        for n in 1...60 {
            let t = date.addingTimeInterval(-Double(n) * 600)
            guard let p = stream(at: t) else { return t }
            if p.towardsLeft != s.towardsLeft { return min(p.slackAt, date) }
        }
        return s.slackAt.addingTimeInterval(-6.2 * 3600)
    }

    /// Half the slack-water window, seconds, from the day's tidal coefficient (rulebook P15, web app slackHalf):
    /// 22.5 − (coef − 20) × 0.2 minutes, between 2.5 and 22.5 (5 min in all at strong springs, 45 at weak neaps); 15 if unknown.
    func slackHalf(at date: Date) -> TimeInterval {
        let c = levelDatum == "chart datum" ? coefficient(on: date) : nil
        let minutes = c.map { min(22.5, max(2.5, 22.5 - Double($0 - 20) * 0.2)) } ?? 15
        return minutes * 60
    }

    /// Slack water within `slackHalf` either side of a turn; the rest of the run in thirds.
    /// Each run is measured between its own two slacks, which aren't always 6 hours apart.
    func streamStage(at date: Date) -> StreamStage? {
        guard let s = stream(at: date), let a = streamStart(at: date) else { return nil }
        let run = s.slackAt.timeIntervalSince(a), f = date.timeIntervalSince(a) / (run == 0 ? 1 : run), half = slackHalf(at: date)
        if date.timeIntervalSince(a) < half || s.slackAt.timeIntervalSince(date) < half { return .slack }
        return f < 1.0 / 3 ? .speedingUp : f > 2.0 / 3 ? .slowingDown : .maxSpeed
    }
}
