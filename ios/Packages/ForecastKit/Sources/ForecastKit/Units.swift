import Foundation

/// House style (project brief): metric (km/h, m, °C, mb), except wind, shown in knots (William, 23 Dec 2026), 24-hour times ("06:18"), unit right beside the number ("1.2m", "6s").
/// US beaches (launch with the US and Canada, William, 24 Dec 2026): feet, °F, miles, and mph in the wind's brackets; wind
/// itself stays in knots and pressure in mb. Canada stays metric. Agreed with the "Add US and Canadian beaches" thread so the
/// web app and the iPhone app match. The app sets `imperial` for the beach it shows (Forecast.imperial).
public enum Units {
    nonisolated(unsafe) public static var imperial = false

    public static func clock(_ date: Date, in zone: TimeZone) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let c = cal.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour!, c.minute!)
    }

    public static func metres(_ m: Double) -> String {
        guard imperial else { return String(format: "%.1fm", m) }
        let ft = m * 3.28084
        return ft < 10 ? String(format: "%.1fft", ft) : "\(Int(ft.rounded()))ft"
    }
    /// Swell and wave heights are in FEET in every country (William, 24 Dec 2026: "all swell in the app should be in ft");
    /// tide heights, distances and temperatures keep the beach's own units. Same rounding as the web app: the largest waves
    /// round up (a 1.04m wave reads "4ft"), never below 1ft; `typicalWaves` rounds to the nearest foot.
    public static func waves(_ m: Double) -> String { "\(max(1, Int((m * 3.28084 - 0.16).rounded(.up))))ft" }
    public static func typicalWaves(_ m: Double) -> String { "\(max(1, Int((m * 3.28084).rounded())))ft" }
    /// Swell size as "forecast height-largest", like the wind's "average-gusts" (William, 28 Dec 2026; was "<3ft"). The first is the
    /// significant height official forecasts give (the average of the biggest third); without one, largest / 1.8 stands in for it.
    /// "<1ft" when both come to the same whole foot. Same as the web app's swellSize.
    public static func usualWaveM(maxM: Double, sigM: Double?) -> Double { sigM ?? maxM / 1.8 }
    public static func swellRange(maxM: Double, sigM: Double?) -> String {
        let lo = max(1, Int((usualWaveM(maxM: maxM, sigM: sigM) * 3.28084).rounded())), hi = waves(maxM)
        return lo < (Int(hi.dropLast(2)) ?? 0) ? "\(lo)-\(hi)" : "<" + hi
    }
    public static func seconds(_ s: Double) -> String { "\(Int(s.rounded()))s" }
    public static func kmh(_ v: Double) -> String { imperial ? "\(Int((v / 1.609344).rounded()))mph" : "\(Int(v.rounded()))km/h" }

    /// Wind is SHOWN in knots (William, 23 Dec 2026); the data and thresholds stay in km/h.
    public static func knotsValue(fromKmh v: Double) -> Int { Int((v / 1.852).rounded()) }
    public static func knots(fromKmh v: Double) -> String { "\(knotsValue(fromKmh: v))kn" }

    /// Beaufort force from a km/h wind speed (same bands as the web app's bft, in knots).
    public static func beaufort(fromKmh v: Double) -> Int {
        let k = Int((v / 1.852).rounded())
        return [1, 4, 7, 11, 17, 22, 28, 34, 41, 48, 56, 64].firstIndex { k < $0 } ?? 12
    }

    /// Wind pop-up style: "12kn (22km/h, Force 4)".
    public static func windDetail(fromKmh v: Double) -> String { "\(knots(fromKmh: v)) (\(kmh(v)), Force \(beaufort(fromKmh: v)))" }
    public static func celsius(_ c: Double) -> String { imperial ? "\(Int((c * 9 / 5 + 32).rounded()))°F" : "\(Int(c.rounded()))°C" }
    public static func millibars(_ mb: Double) -> String { "\(Int(mb.rounded()))mb" }
    public static func kilometres(_ km: Double) -> String {
        let v = imperial ? km / 1.609344 : km, u = imperial ? "mi" : "km"
        return v < 10 ? String(format: "%.1f", v) + u : "\(Int(v.rounded()))" + u
    }

    /// "+0.4m" / "−1.2m" (true minus sign) for "from now" tide changes.
    public static func signedMetres(_ m: Double) -> String {
        (m >= 0 ? "+" : "−") + metres(abs(m))
    }

    /// "2h 15m", "40m".
    public static func duration(_ seconds: TimeInterval) -> String {
        let m = max(0, Int((seconds / 60).rounded())), h = m / 60
        return h > 0 ? "\(h)h" + (m % 60 > 0 ? " \(m % 60)m" : "") : "\(m)m"
    }

    private static let rose = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
    public static func compass(_ deg: Double) -> String {
        rose[Int((deg.truncatingRemainder(dividingBy: 360) + 360) / 22.5 + 0.5) % 16]
    }
}

/// Freemium rule (William, 19 Dec 2026): free = live "now" conditions only; any future time, even +1h, needs a subscription.
/// No free trial. The ‹ › time buttons always show; for a non-subscriber they open the subscribe prompt.
public enum Access {
    /// How far ahead the app shows: now + 5 days (William, 23 Dec 2026). The ‹ › buttons and picker stop there.
    public static let rangeDays = 5.0
    public static func inRange(_ date: Date, now: Date = Date()) -> Bool {
        date <= now.addingTimeInterval(rangeDays * 86400)
    }

    /// The subscription barrier. OFF for the beta: all 5 days are open to everyone (William, 27 Dec 2026: "for now make the
    /// 5-day forecast available, then when we're live we'll put up the payment barrier"). Set true for the App Store launch.
    nonisolated(unsafe) public static var paywallOn = true   // ON for the App Store launch (William, 30 Dec 2026: paid from day one)

    public static func canView(_ date: Date, now: Date = Date(), subscribed: Bool) -> Bool {
        if subscribed || !paywallOn { return true }
        let hourStart = floor(now.timeIntervalSince1970 / 3600) * 3600
        return date.timeIntervalSince1970 < hourStart + 3600
    }
}
