import Foundation

/// The pop-ups behind the header facts and Today's Tidal Intensity, word for word as the web app's FACT_READ and
/// intensityRead (app.js). Each item is one paragraph in Markdown (**bold**); "### " starts a heading. The first paragraph
/// is the lead. When the web wording changes, change it here too.
public enum Readings {
    /// Marks the first paragraph as the larger key point (web withLead), for ReadingView.
    public static func lead(_ ps: [String]) -> [String] { ps.isEmpty ? ps : ["@lead " + ps[0]] + ps.dropFirst() }
    public static let factNames = ["water": "Water temperature", "uv": "UV index", "pressure": "Air pressure", "vis": "Visibility", "weather": "Weather"]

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
        case "weather": return weather(f, now, atNow)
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

    /// The weather in words, from the WMO code (web skyWord).
    public static func skyWord(_ h: HourlyConditions?) -> String? {
        guard let c = h?.weatherCode else { return nil }
        let night = h?.isDay == 0
        switch Int(c) {
        case 0: return night ? "Clear" : "Sunny"
        case 1: return night ? "Mostly clear" : "Mostly sunny"
        case 2: return "Partly cloudy"
        case 3: return "Cloudy"
        case 48: return "Freezing fog"
        case 4..<50: return "Fog"
        case 51: return "Light drizzle"
        case 53: return "Drizzle"
        case 55: return "Heavy drizzle"
        case 56, 57: return "Freezing drizzle"
        case 61: return "Light rain"
        case 63: return "Rain"
        case 65: return "Heavy rain"
        case 66, 67: return "Freezing rain"
        case 71: return "Light snow"
        case 73: return "Snow"
        case 75: return "Heavy snow"
        case 77: return "Snow grains"
        case 80: return "Light showers"
        case 81: return "Showers"
        case 82: return "Heavy showers"
        case 85: return "Snow showers"
        case 86: return "Heavy snow showers"
        case 96, 99: return "Thunderstorms with hail"
        case 95...: return "Thunderstorms"
        default: return "Rain"
        }
    }
    static func wet(_ h: HourlyConditions) -> Bool { (h.weatherCode ?? 0) >= 51 }
    static func snowy(_ h: HourlyConditions) -> Bool { [71, 73, 75, 77, 85, 86].contains(h.weatherCode ?? 0) }
    static func rainAmount(_ mm: Double) -> String {
        if Units.imperial { return mm / 25.4 < 0.01 ? "under 0.01in" : String(format: "%.2fin", mm / 25.4) }
        return mm < 0.1 ? "under 0.1mm" : String(format: "%.1fmm", mm)
    }

    /// The Weather pop-up behind the icon and temperature: the hour shown in detail (web FACT_READ.weather; William, 30 Dec 2026).
    /// "@row Name\tvalue" is one line of the list ("\tkey" at the end = tap the name for that fact's own pop-up), "@warn " a warning, "@when " the small note.
    static func weather(_ f: Forecast, _ now: Date, _ atNow: Bool = true) -> [String] {
        guard let h = f.conditions(at: now), let word = skyWord(h), let c = h.airC else { return ["There's no weather forecast for this time."] }
        func low(_ s: String) -> String { s.prefix(1).lowercased() + s.dropFirst() }
        let at = atP(now, f, atNow)
        var feel = ""
        if let x = h.feelsC {
            let colder = x.rounded() < c.rounded() && (h.windKmh.map { Units.beaufort(fromKmh: $0) } ?? 0) >= 3
            feel = deg(x) != deg(c) ? ", but it feels like **\(deg(x))**" + (colder ? " in the wind" : "") : ", and that's how it feels too"
        }
        var out = ["**\(word)** \(at) and **\(deg(c))**\(feel)."]
        let next = f.hours.filter { $0.t > h.t && $0.t <= h.t.addingTimeInterval(6 * 3600) && $0.weatherCode != nil }
        if let s = ([h] + next).first(where: { ($0.weatherCode ?? 0) >= 95 }) {
            out.append("@warn Thunderstorms are forecast \(s.t == h.t ? at : "around " + Units.clock(s.t, in: f.zone)). Lightning tends to strike the highest point around, and on open water or an open beach that can be you.")
        }
        func row(_ k: String, _ v: String, _ more: String? = nil) { out.append("@row \(k)\t\(v)" + (more.map { "\t" + $0 } ?? "")) }
        let snow = snowy(h)
        if let x = today(f, now).compactMap(\.waterC).min() { row("Water temperature", deg(x), "water") }   // the day's coldest, as its own reading says
        // Chance of rain only when this hour is forecast dry: it's another model's figure and could contradict the rain itself.
        if let r = h.rainMm {
            row(snow ? "Snow" : "Rain", wet(h) || r > 0 ? "\(rainAmount(r))\(snow ? " (melted)" : "") in the hour"
                : "None forecast" + (h.rainChance.map { " (\(Int($0.rounded()))% chance)" } ?? ""))
        }
        if let k = h.windKmh {
            row("Wind", Units.knots(fromKmh: k) + (h.gustKmh.map { ", gusts " + Units.knots(fromKmh: $0) } ?? "") + (h.windFromDeg.map { ", from the " + Units.compass($0) } ?? ""))
        }
        if let x = h.cloudPct { row("Cloud cover", "\(Int(x.rounded()))%") }
        if let x = h.humidityPct { row("Humidity", "\(Int(x.rounded()))%") }
        if let x = h.pressureMb { row("Air pressure", Units.millibars(x), "pressure") }
        // The day's UV peak, as the main page used to show it, with this hour's figure in daylight (30 Dec 2026).
        if let peak = today(f, now).compactMap(\.uv).max() {
            row("UV index", (h.isDay != 0 ? h.uv.map { uvText($0) + ", " } ?? "" : "") + "day's peak \(uvText(peak))", "uv")
        }
        // How far you can see and what light there is, read together (William, 30 Dec 2026).
        let light = self.light(f, now, h, at)
        if let l = light { out += ["### Visibility and light", l.text] }
        if let x = h.visibilityKm { row("Visibility", seeing(x), "vis") }
        if let l = light { row("Sun", l.sun); row("Moon", l.moon) }
        if next.count >= 3, let last = next.last, let lastWord = skyWord(last) {
            let end = Units.clock(last.t, in: f.zone), turn = next.first { wet($0) != wet(h) }, chance = next.compactMap(\.rainChance).max() ?? 0
            let first: String
            if wet(h) {
                first = turn.map { "The \(snow ? "snow" : "rain") is forecast to stop around **\(Units.clock($0.t, in: f.zone))**." } ?? "The \(snow ? "snow" : "rain") carries on until at least **\(end)**."
            } else if let t = turn {
                first = "The forecast has \(low(skyWord(t) ?? "rain")) from around **\(Units.clock(t.t, in: f.zone))**."
            } else {
                first = "No rain is forecast up to **\(end)**" + (chance >= 30 ? ", though there's up to a \(Int(chance.rounded()))% chance of some" : "") + "."
            }
            var then = ""
            if let lc = last.airC {
                then = " By **\(end)** the forecast is \(low(lastWord)) and \(deg(lc))"
                if let x = last.feelsC, deg(x) != deg(lc) { then += ", feeling like \(deg(x))" }
                then += "."
            }
            out += ["### The next few hours", first + then]
        }
        if h.feelsC != nil {
            out += ["### What \"feels like\" means", "It allows for the wind, the humidity and the sun, for someone who is dry. Wet skin or a wet wetsuit loses heat faster, so out of the water in a wind it can feel colder still."]
        }
        out.append("@when Showers are hard to time exactly, and the weather on the coast can differ from a mile inland.")
        return out
    }

    /// Daylight, twilight, moonlight or dark at the time shown, with the day's sun and moon times (web lightRead).
    static func light(_ f: Forecast, _ t: Date, _ h: HourlyConditions, _ at: String) -> (sun: String, moon: String, text: String)? {
        guard let lat = f.lat, let lon = f.lon else { return nil }
        let t0 = f.midnight(t), noon = t0.addingTimeInterval(12 * 3600), clock = { (d: Date) in Units.clock(d, in: f.zone) }
        let s = Sky.sun(noon, lat: lat, lon: lon), tw = Sky.sun(noon, lat: lat, lon: lon, height: -6), m = Sky.moon(t0, lat: lat, lon: lon)
        var moon = [("rises", m.rise), ("sets", m.set)].compactMap { x in x.1.map { (x.0, $0) } }.sorted { $0.1 < $1.1 }.map { "\($0.0) \(clock($0.1))" }.joined(separator: ", ")
        if m.rise == nil { moon += m.set == nil ? "no rise or set" : ", no moonrise" } else if m.set == nil { moon += ", no moonset" }
        let up = Sky.moonHeight(t, lat: lat, lon: lon), lit = Sky.moonLit(t), c = h.weatherCode ?? 3
        let glow = up <= 0 ? "The moon isn't up, so there's no moonlight." : up < 5 || lit < 0.4 ? "The moon is up but gives very little light."
            : c <= 1 ? (lit >= 0.9 ? "There's bright moonlight." : "There's some moonlight.")
            : c == 2 ? "The moon is up, with some cloud that may cover it." : "The moon is up, but cloud is likely to hide it."   // same limits as rulebook G5
        guard let rise = s.rise, let set = s.set else {   // no sunrise or sunset that day
            return h.isDay == 1 ? ("up all day", moon, "It's **daylight** \(at).") : ("doesn't rise", moon, "It's **dark** \(at). \(glow)")
        }
        let sun = "rises \(clock(rise)), sets \(clock(set))"
        if t >= rise && t < set { return (sun, moon, "It's **daylight** \(at), and the sun sets at **\(clock(set))**.") }
        if t < rise, let a = tw.rise, t >= a { return (sun, moon, "It's **getting light** \(at): the sun rises at **\(clock(rise))**.") }
        if t >= set, let b = tw.set, t < b { return (sun, moon, "The **light is fading** \(at): the sun set at **\(clock(set))**.") }
        return (sun, moon, "It's **dark** \(at): the sun \(t < rise ? "rises" : "set") at **\(clock(t < rise ? rise : set))**. \(glow)")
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
        // The day's heights, off the main page since 30 Dec 2026 (William).
        let rows = f.dayTurns(on: t).map { "@row \($0.type == .high ? "High" : "Low") water \(Units.clock($0.t, in: f.zone))\t\(Units.metres($0.heightM))" }
        let us = [", USA", ", US"].contains { (f.label ?? "").hasSuffix($0) }
        let heights = rows.isEmpty ? [] : rows + ["@when Heights are above chart datum (\(us ? "the average level of the lowest tide each day" : "the level of the lowest tides"))."]
        return lead + ["\(dw) moon is **\(m)**, \(Int(a.rounded())) days after the last new moon."] + heights + ["The bar fills from weak neaps on the left to strong springs on the right. It compares this day's tidal range with the last two weeks and the next few days.",
                "### Strong springs", "At **new moon** and **full moon**, the sun and the moon are in a line. The sun's pull adds to the moon's, so the tide waves that travel along our coasts are bigger: higher highs, lower lows, and the fastest tidal streams. The name has nothing to do with the season: the tide \"springs up\".",
                "### Weak neaps", "At the **first quarter** and **last quarter** (the half moons), the sun pulls at right angles to the moon and partly cancels it out. The tide waves are smaller: lower highs, higher lows, and gentler streams.",
                "### The fortnightly rhythm", "So the tides swing from strong springs to weak neaps and back about every two weeks, taking about a week each way. \(os ? "Usually" : "Around the UK") the biggest tides come a day or two after the new or full moon, because the sea takes time to respond. The very biggest strong springs of the year come around the equinoxes in March and September.",
                "### What's coming", coming,
                "### What it means for you", "On strong springs \(runs)the sea comes further up the beach at high water and goes further out at low water, so the beach changes fast in the middle of the tide. On weak neaps \(streams ? "the streams are gentler and " : "")the sea moves less, which makes them a better time for beginners, families and longer trips."]
    }
}
