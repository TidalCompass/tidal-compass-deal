import Foundation

/// The pop-ups behind the header facts and Today's Tidal Intensity, word for word as the web app's FACT_READ and
/// intensityRead (app.js). Each item is one paragraph in Markdown (**bold**); "### " starts a heading. The first paragraph
/// is the lead. When the web wording changes, change it here too.
public enum Readings {
    /// Marks the first paragraph as the larger key point (web withLead), for ReadingView.
    public static func lead(_ ps: [String]) -> [String] { ps.isEmpty ? ps : ["@lead " + ps[0]] + ps.dropFirst() }
    public static let factNames = ["water": "Water temperature", "uv": "UV index", "pressure": "Air pressure", "vis": "Visibility"]

    static func overseas(_ f: Forecast) -> Bool {
        let l = f.label ?? ""; return [", USA", ", US", ", Canada", ", CA"].contains { l.hasSuffix($0) }
    }
    static func deg(_ c: Double) -> String { Units.celsius(c) }
    static func smallCm(_ c: Double) -> String {
        Units.imperial ? String(format: c < 5 ? "%.1fin" : "%.0fin", c / 2.54) : "\(Int(c.rounded()))cm"
    }
    static func tideM(_ m: Double) -> String {
        let v = Units.imperial ? m * 3.28084 : m
        return String(format: "%.1f", v).replacingOccurrences(of: "-0.0", with: "0.0") + (Units.imperial ? "ft" : "m")
    }
    public static func seeing(_ km: Double) -> String {
        let u = Units.imperial ? km / 1.609344 : km
        return (u >= 10 ? "\(Int(u.rounded()))" : String(format: "%.1f", u)) + (Units.imperial ? " miles" : "km")
    }
    /// UV as the header shows it: one decimal below 1, so a dull winter day isn't shown as 0.
    public static func uvText(_ u: Double) -> String { u > 0 && u < 0.95 ? String(format: "%.1f", u) : "\(Int(u.rounded()))" }

    static func dayP(_ t: Date, _ f: Forecast) -> String {
        let w = dayWord(t, f); return w == "Today's" ? "today" : w == "Tomorrow's" ? "tomorrow" : "on " + w.dropLast(2)
    }
    static func forDay(_ t: Date, _ f: Forecast) -> String { let d = dayP(t, f); return d.hasPrefix("on ") ? "for " + d.dropFirst(3) : "for " + d }
    static func atP(_ t: Date, _ f: Forecast, _ atNow: Bool) -> String {
        if atNow { return "right now" }
        let d = dayP(t, f); return "at \(Units.clock(t, in: f.zone))" + (d == "today" ? "" : " " + d)
    }

    static func today(_ f: Forecast, _ now: Date) -> [HourlyConditions] {
        let k = f.dayKey(now); return f.hours.filter { f.dayKey($0.t) == k }
    }

    /// The fact pop-ups read the chosen day and time (27 Dec 2026: the top section follows the time you choose), worded
    /// "today", "tomorrow" or "on Thursday", and "right now" or "at 19:00 on Thursday" (web dayP / atP).
    public static func fact(_ key: String, _ f: Forecast, now: Date = Date(), atNow: Bool = true) -> [String] {
        switch key {
        case "water": return water(f, now)
        case "uv": return uv(f, now)
        case "pressure": return pressure(f, now, atNow)
        default: return vis(f, now, atNow)
        }
    }

    static func water(_ f: Forecast, _ now: Date) -> [String] {
        guard let c = today(f, now).compactMap(\.waterC).min() else { return ["There's no water temperature forecast \(forDay(now, f))."] }
        let os = overseas(f)
        let band: (String, String) = c < 6 ? ("**very cold**", "Even people used to winter sea keep their time in the water short at this temperature, and a fall in from a board or kayak is serious. Cold water shock and losing the use of your hands come quickly.")
            : c < 11 ? ("**cold**", "This is winter water. Your body reacts to it within seconds, even if you're in the sea all year.")
            : c < 15 ? ("**cool**", "It still takes your breath away when you get in, and you'll cool down faster than you think if you stay in long.")
            : c < 18 ? ("**fresh**", "Comfortable for many people, but a wetsuit still helps if you'll be in or on the water for long.")
            : c >= 22 && os ? ("**warm**", "Most people are comfortable in it for a long time, but you still lose heat in the water.")
            : ("**mild**", (os ? "" : "This is about as warm as the sea gets here. ") + "You can stay in longer, but you still lose heat in the water.")
        var out = ["The sea is about **\(deg(c))** \(dayP(now, f)) at its coldest, which is \(band.0).", band.1]
        if !(os && c >= 22) { out.append("For the first minute in cold water you'll gasp and breathe fast: that's **cold water shock**. Get in slowly, and let your breathing settle before you swim or climb back on. If you fall in unexpectedly, float on your back for a minute until it passes.") }
        if c < 15 { out.append((c < 11 ? "Gloves, boots and a hat make a real difference. " : "") + "Dress for falling in, not just for the air. Keep time in the water short, get out before you feel numb, and get warm straight away. You can keep getting colder for a while after you get out (the **afterdrop**), so have warm layers and a hot drink ready.") }
        out.append("This is the forecast for the sea off \(f.name), which can differ from the shallow water near the beach by a degree or so.")
        return out
    }

    static func uv(_ f: Forecast, _ now: Date) -> [String] {
        let hs = today(f, now).filter { $0.uv != nil }
        guard let pk = hs.max(by: { $0.uv! < $1.uv! }), let u = pk.uv else { return ["There's no UV forecast \(forDay(now, f))."] }
        let band: (String, String) = u < 3 ? ("**low**", "You don't need sun protection \(dayP(now, f)).")
            : u < 6 ? ("**moderate**", "Use sun cream on your face, neck and the backs of your shoulders, and wear sunglasses on the beach.")
            : u < 8 ? ("**high**", "You'll burn in well under an hour. Use water-resistant sun cream, cover up with a top and hat, and find some shade on the beach.")
            : ("**very high**", "You can burn in 15 to 20 minutes. Cover up, use water-resistant sun cream often, and avoid the middle of the day.")
        return ["The UV index peaks at **\(uvText(u))** \(dayP(now, f))\(u >= 1 ? ", around **\(Units.clock(pk.t, in: f.zone))**" : ""), which is \(band.0). \(band.1)",
                "Water and wet sand reflect sunlight, so you get more UV in the sea than on land, and water washes sun cream off. " + (u < 3 ? "Low sun can still dazzle you on the water, so it's worth knowing where your landmarks are before you head out." : "Put more on after you've been in the water, and keep an eye on children.")]
    }

    static func pressure(_ f: Forecast, _ now: Date, _ atNow: Bool = true) -> [String] {
        guard let p = f.conditions(at: now)?.pressureMb else { return ["There's no air pressure forecast for this time."] }
        let d = f.conditions(at: now.addingTimeInterval(6 * 3600))?.pressureMb.map { $0 - p }
        let band = p < 990 ? "**very low**: a deep area of low pressure, which usually brings strong winds and rough seas"
            : p < 1005 ? "**low**: unsettled weather, often windy and wet"
            : p < 1022 ? "**about average**"
            : "**high**: settled weather, often light winds and calm seas"
        var first = "The air pressure is **\(Int(p.rounded()))mb**\(atNow ? "" : " " + atP(now, f, atNow)), which is \(band)."
        if let d {
            first += " Over the next 6 hours it's " + (abs(d) < 1.5 ? "**steady**, so the weather shouldn't change much"
                : d < 0 ? "**falling** by \(Int((-d).rounded()))mb, " + (d <= -6 ? "which is fast: expect the wind to pick up and the sea to get rougher" : "so the weather may turn more unsettled and windier")
                : "**rising** by \(Int(d.rounded()))mb, so the weather should settle" + (d >= 6 ? ", though a fast rise can bring a blustery spell first" : "")) + "."
        }
        let os = overseas(f), big = f.bigTide ?? true
        let what = big ? "the tide tables say" : "usual"
        let dp = dayP(now, f)
        let effect = p < 1003 ? "\(dp) the sea may be around **\(smallCm(1013 - p)) higher** than \(what). With strong onshore wind this can add up to a storm surge."
            : p > 1023 ? "\(dp) it may be around **\(smallCm(p - 1013)) lower** than \(what)." : "\(dp) the difference is small."
        let allow = os ? "The tide times and heights in this app are predictions for average pressure, so they don't allow for it."
            : "The \(f.streams != nil ? "Met Office" : "Copernicus") sea levels in this app already allow for it."
        return [first, "Average at sea level is about 1013mb.",
                "Pressure also moves the sea itself. Each 1mb below average lets the sea rise about \(smallCm(1)) higher than the normal tide, so \(effect) \(allow)"]
    }

    static func vis(_ f: Forecast, _ now: Date, _ atNow: Bool = true) -> [String] {
        guard let km = f.conditions(at: now)?.visibilityKm else { return ["There's no visibility forecast for this time."] }
        let band: (String, String) = km < 1 ? ("**fog**", "Boats can't see you and you can lose sight of the shore very quickly. Even close to the beach it's very hard to see or be seen.")
            : km < 4 ? ("**poor**", "It's hard to see landmarks, and hard for boats and people on the shore to see you. Stay close in and somewhere you're easy to find.")
            : km < 10 ? ("**moderate**", "You'll see the coast clearly, but things further out are hazy.")
            : ("**good**", "You can see a long way, which makes it easier to pick landmarks and spot boats.")
        return ["Visibility is about **\(seeing(km))** \(atP(now, f, atNow)), which is \(band.0).", band.1,
                "From a boat, a head in the water or a low kayak is hard to spot even on a clear day. Bright colours, a bright hat or a tow float make you much easier to see, and tell someone on the shore where you're going."]
    }

    /// "Today's", "Tomorrow's" or the weekday ("Monday's") for the day shown (web dayWord).
    public static func dayWord(_ t: Date, _ f: Forecast, now: Date = Date()) -> String {
        let k = f.dayKey(t)
        if k == f.dayKey(now) { return "Today's" }
        if k == f.dayKey(now.addingTimeInterval(86400)) { return "Tomorrow's" }
        let df = DateFormatter(); df.locale = Locale(identifier: "en_GB"); df.timeZone = f.zone; df.dateFormat = "EEEE"
        return df.string(from: t) + "'s"
    }

    /// Today's Tidal Intensity pop-up (web intensityRead).
    public static func intensity(_ t: Date, _ f: Forecast, now: Date = Date()) -> [String] {
        let syn = Sky.synodic, a = Sky.moonAge(t), half = syn / 2, d = a.truncatingRemainder(dividingBy: half), cf = f.coefficient(on: t), dw = dayWord(t, f, now: now)
        let syz = t.addingTimeInterval((half - d) * 86400), quart = t.addingTimeInterval(((d < half / 2 ? half / 2 : 1.5 * half) - d) * 86400)
        let nextBig = a < half ? "full moon" : "new moon"
        let nextHalf = a < half ? (d < half / 2 ? "first quarter" : "last quarter") : (d < half / 2 ? "last quarter" : "first quarter")
        let k = f.dayKey(t), ps = f.tides
        let rngs = zip(ps.dropFirst(), ps).filter { f.dayKey($0.0.t) == k || f.dayKey($0.1.t) == k }.map { abs($0.0.heightM - $0.1.heightM) }
        let rng = rngs.max()
        let word: String? = cf.map { $0 < 45 ? "**weak neaps**" : $0 > 85 ? "**strong springs**" : d < half / 2 ? "**easing** from strong springs towards weak neaps" : "**building** from weak neaps towards strong springs" }
        var nm = Sky.moonName(a).lowercased(); if nm.hasSuffix(" moon") { nm.removeLast(5) }
        let m = nm.contains("quarter") ? "at its " + nm : nm
        let df = DateFormatter(); df.locale = Locale(identifier: "en_GB"); df.timeZone = f.zone; df.dateFormat = "EEEE d MMMM"
        let streams = f.streams != nil, os = overseas(f)
        let lead = word.map { ["The tides are \($0)" + (rng.map { ", with the sea rising and falling up to **\(tideM($0))** between high and low water" } ?? "") + "."] } ?? []
        let coming = [(quart, "The next \(nextHalf) is around **\(df.string(from: quart))**, so expect weak neaps a day or two after."),
                      (syz, "The next \(nextBig) is around **\(df.string(from: syz))**, so expect strong springs a day or two after.")]
            .sorted { $0.0 < $1.0 }.map(\.1).joined(separator: " ")
        let runs = !streams ? "" : "the streams " + (f.beach == "deal" ? "at Deal run hardest, especially going north" : "at \(f.name) run hardest") + ", "
        return lead + ["\(dw) moon is **\(m)**, \(Int(a.rounded())) days after the last new moon.",
                "The bar fills from weak neaps on the left to strong springs on the right. It compares this day's tidal range with the last two weeks and the next few days.",
                "### Strong springs", "At **new moon** and **full moon**, the sun and the moon are in a line. The sun's pull adds to the moon's, so the tide waves that travel along our coasts are bigger: higher highs, lower lows, and the fastest tidal streams. The name has nothing to do with the season: the tide \"springs up\".",
                "### Weak neaps", "At the **first quarter** and **last quarter** (the half moons), the sun pulls at right angles to the moon and partly cancels it out. The tide waves are smaller: lower highs, higher lows, and gentler streams.",
                "### The fortnightly rhythm", "So the tides swing from strong springs to weak neaps and back about every two weeks, taking about a week each way. \(os ? "Usually" : "Around the UK") the biggest tides come a day or two after the new or full moon, because the sea takes time to respond. The very biggest strong springs of the year come around the equinoxes in March and September.",
                "### What's coming", coming,
                "### What it means for you", "On strong springs \(runs)the sea comes further up the beach at high water and goes further out at low water, so the beach changes fast in the middle of the tide. On weak neaps \(streams ? "the streams are gentler and " : "")the sea moves less, which makes them a better time for beginners, families and longer trips."]
    }
}
