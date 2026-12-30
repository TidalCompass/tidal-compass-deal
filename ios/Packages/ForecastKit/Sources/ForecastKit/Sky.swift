import Foundation

/// Sun and moon rise and set, and the moon's phase, worked out on the phone like the web app (app.js SC, moonAge).
/// Formulas after SunCalc by Vladimir Agafonkin (BSD-2-Clause), https://github.com/mourner/suncalc
public enum Sky {
    private static let rad = Double.pi / 180, J1970 = 2440588.0, J2000 = 2451545.0, e = rad * 23.4397, DAY = 86400.0
    private static func toDays(_ t: Date) -> Double { t.timeIntervalSince1970 / DAY - 0.5 + J1970 - J2000 }
    private static func fromJ(_ j: Double) -> Date { Date(timeIntervalSince1970: (j + 0.5 - J1970) * DAY) }
    private static func ra(_ l: Double, _ b: Double) -> Double { atan2(sin(l) * cos(e) - tan(b) * sin(e), cos(l)) }
    private static func dec(_ l: Double, _ b: Double) -> Double { asin(sin(b) * cos(e) + cos(b) * sin(e) * sin(l)) }
    private static func alt(_ H: Double, _ phi: Double, _ d: Double) -> Double { asin(sin(phi) * sin(d) + cos(phi) * cos(d) * cos(H)) }
    private static func sid(_ d: Double, _ lw: Double) -> Double { rad * (280.16 + 360.9856235 * d) - lw }
    private static func refr(_ h: Double) -> Double { let h = max(h, 0); return 0.0002967 / tan(h + 0.00312536 / (h + 0.08901179)) }

    /// Sunrise and sunset on the day around `t` (pass midday).
    /// `height` is the sun's height in degrees: -6 gives the ends of twilight.
    public static func sun(_ t: Date, lat: Double, lon: Double, height: Double = -0.833) -> (rise: Date?, set: Date?) {
        let lw = rad * -lon, phi = rad * lat, d = toDays(t), J0 = 0.0009
        let n = (d - J0 - lw / (2 * .pi)).rounded(), ds = J0 + lw / (2 * .pi) + n
        let M = rad * (357.5291 + 0.98560028 * ds)
        let L = M + rad * (1.9148 * sin(M) + 0.02 * sin(2 * M) + 0.0003 * sin(3 * M)) + rad * 102.9372 + .pi, de = dec(L, 0)
        let noon = J2000 + ds + 0.0053 * sin(M) - 0.0069 * sin(2 * L)
        let c = (sin(height * rad) - sin(phi) * sin(de)) / (cos(phi) * cos(de))
        guard abs(c) <= 1 else { return (nil, nil) }   // no sunrise or sunset that day (far north in summer or winter)
        let w = acos(c)
        let set = J2000 + J0 + (w + lw) / (2 * .pi) + n + 0.0053 * sin(M) - 0.0069 * sin(2 * L)
        return (fromJ(noon - (set - noon)), fromJ(set))
    }

    /// The moon's height above the horizon in degrees.
    public static func moonHeight(_ t: Date, lat: Double, lon: Double) -> Double { moonAlt(t, lat: lat, lon: lon) / rad }
    /// How much of the moon is lit, 0 to 1.
    public static func moonLit(_ t: Date) -> Double { (1 - cos(2 * .pi * moonAge(t) / synodic)) / 2 }

    private static func moonAlt(_ t: Date, lat: Double, lon: Double) -> Double {
        let lw = rad * -lon, phi = rad * lat, d = toDays(t)
        let L = rad * (218.316 + 13.176396 * d), M = rad * (134.963 + 13.064993 * d), F = rad * (93.272 + 13.22935 * d)
        let l = L + rad * 6.289 * sin(M), b = rad * 5.128 * sin(F), h = alt(sid(d, lw) - ra(l, b), phi, dec(l, b))
        return h + refr(h)
    }

    /// Moonrise and moonset within the day starting at `t0` (local midnight); either can be missing on some days.
    public static func moon(_ t0: Date, lat: Double, lon: Double) -> (rise: Date?, set: Date?) {
        let hc = 0.133 * rad
        func at(_ hr: Double) -> Double { moonAlt(t0.addingTimeInterval(hr * 3600), lat: lat, lon: lon) - hc }
        var h0 = at(0), rise: Double? = nil, set: Double? = nil
        var i = 1.0
        while i <= 24 {
            let h1 = at(i), h2 = at(i + 1), a = (h0 + h2) / 2 - h1, b = (h2 - h0) / 2, xe = -b / (2 * a), ye = (a * xe + b) * xe + h1, D = b * b - 4 * a * h1
            var roots = 0, x1 = 0.0, x2 = 0.0
            if D >= 0 {
                let dx = D.squareRoot() / (abs(a) * 2); x1 = xe - dx; x2 = xe + dx
                if abs(x1) <= 1 { roots += 1 }
                if abs(x2) <= 1 { roots += 1 }
                if x1 < -1 { x1 = x2 }
            }
            if roots == 1 { if h0 < 0 { rise = i + x1 } else { set = i + x1 } }
            else if roots == 2 { rise = i + (ye < 0 ? x2 : x1); set = i + (ye < 0 ? x1 : x2) }
            if rise != nil && set != nil { break }
            h0 = h2; i += 2
        }
        return (rise.map { t0.addingTimeInterval($0 * 3600) }, set.map { t0.addingTimeInterval($0 * 3600) })
    }

    /// The moon's age in days since new moon (web moonAge), from the new moon of 6 Jan 2000 18:14 UTC and the mean month.
    public static let synodic = 29.530588853
    public static func moonAge(_ t: Date) -> Double {
        let a = ((t.timeIntervalSince1970 - 947182440) / DAY).truncatingRemainder(dividingBy: synodic)
        return a < 0 ? a + synodic : a
    }
    public static func moonName(_ age: Double) -> String {
        ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Third quarter", "Waning crescent"][Int((age / synodic) * 8 + 0.5) % 8]
    }
}

public extension Forecast {
    /// Local midnight of the day containing `date`, in the beach's time zone.
    func midnight(_ date: Date) -> Date {
        var c = Calendar(identifier: .gregorian); c.timeZone = zone
        return c.startOfDay(for: date)
    }
}
