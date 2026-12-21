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
        if sides.rule == "deal", let r = dealRule(at: date) {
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

    /// William's Deal rule: north from HW−2h to HW+4.5h, then south until the next HW−2h.
    /// Builds for about 3h after slack, then eases for about 3h to the next slack.
    func dealRule(at date: Date) -> (left: Bool, share: Double, turn: Date)? {
        let hw = tides.filter { $0.type == .high }
        guard let i = hw.lastIndex(where: { $0.t.addingTimeInterval(-2 * hour) <= date }) else { return nil }
        let x = date.timeIntervalSince(hw[i].t) / hour
        let cycle = i + 1 < hw.count ? hw[i + 1].t.timeIntervalSince(hw[i].t) / hour : 12.42
        let end = cycle - 2
        if x >= end { return nil }
        let v = x < 4.5 ? sin(.pi * (x + 2) / 6.5) : sin(.pi * (x - 4.5) / (end - 4.5))
        return (x < 4.5, min(1, max(0, v)), hw[i].t.addingTimeInterval((x < 4.5 ? 4.5 : end) * hour))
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
