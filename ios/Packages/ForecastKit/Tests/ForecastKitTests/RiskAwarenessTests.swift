import XCTest
@testable import ForecastKit

/// Risk Awareness and Sea State Overview against the web app's rules (app.js v=199, rulebook "Live rule" paragraphs).
final class RiskAwarenessTests: XCTestCase {
    private let t0 = ISO8601DateFormatter().date(from: "2026-12-22T12:00:00Z")!

    /// The Deal fixture with its streams taken out and one or more made-up hours (Deal faces east, 90°).
    private func beach(_ hours: [[String: Any]], extra: [String: Any] = [:]) throws -> Forecast {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "deal", withExtension: "json", subdirectory: "Fixtures"))
        var d = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        d["streams"] = NSNull()
        d["hours"] = hours.enumerated().map { i, h in
            var o: [String: Any] = ["t": ISO8601DateFormatter().string(from: t0.addingTimeInterval(Double(i) * 3600)), "isDay": 1]
            o.merge(h) { $1 }
            return o
        }
        d.merge(extra) { $1 }
        return try Forecast.decode(JSONSerialization.data(withJSONObject: d))
    }

    func testSwimmingOnshoreForce5AndBigWaves() throws {
        // 20kn onshore = Force 5; largest waves 1.2m; water 11°C.
        let f = try beach([["windKmh": 20 * 1.852, "windFromDeg": 90, "waveMaxM": 1.2, "wavePeriodS": 6, "waterC": 11]])
        let c = try XCTUnwrap(f.riskCard(.swim, at: t0))
        XCTAssertEqual(c.warnings.map(\.text), [
            "Waves up to 4ft: a risk of being knocked over, hard getting in and out; a rough sea to swim in",
            "Onshore wind, F5: rough and choppy, with waves breaking over your face",
        ])
        XCTAssertEqual(c.info, ["Cold water, 11°C: without a wetsuit, cold water shock hits in the first minute, and arms and legs can weaken within 10 minutes (depending on the individual)"])
    }

    func testGentleDayHasOnlyInfoLines() throws {
        let f = try beach([["windKmh": 5 * 1.852, "windFromDeg": 270, "waveMaxM": 0.2, "wavePeriodS": 4, "waterC": 16]])
        let c = try XCTUnwrap(f.riskCard(.swim, at: t0))
        XCTAssertEqual(c.warnings, [])
        XCTAssertEqual(c.info, ["Waves up to 1ft: ankle-high at most"])
        // 1.04m shows as 1.0m, so it is still "up to 1m" (an i, with the getting in and out line).
        let g = try beach([["windKmh": 5 * 1.852, "windFromDeg": 270, "waveMaxM": 1.04]])
        XCTAssertEqual(try XCTUnwrap(g.riskCard(.swim, at: t0)).info,
                       ["Waves up to 4ft: about chest-high. Be careful getting in and out: if the waves break on a steep bank there's a risk of getting knocked over"])
    }

    func testPaddleboardOffshoreAndGusts() throws {
        // Offshore F2 is a serious warning on a board; gusts F5+ join the wind line.
        let f = try beach([["windKmh": 5 * 1.852, "gustKmh": 18 * 1.852, "windFromDeg": 270, "waveMaxM": 0.3]])
        let c = try XCTUnwrap(f.riskCard(.sup, at: t0))
        XCTAssertEqual(c.warnings.first?.level, 2)
        XCTAssertEqual(c.warnings.first?.text, "Offshore wind, F2: it blows you out to sea and is hard to paddle back against; gusts to 18kn can knock you off balance")
    }

    func testDarkFogAndThunder() throws {
        let f = try beach([["windKmh": 2, "windFromDeg": 0, "isDay": 0, "visibilityKm": 0.5, "weatherCode": 95]])
        let c = try XCTUnwrap(f.riskCard(.walk, at: t0))
        XCTAssertEqual(c.warnings.map(\.text), ["Thunderstorms: lightning on an open beach or headland", "Fog: you can't see or be seen", "It's dark"])
    }

    func testActivitiesAndSurf() throws {
        XCTAssertEqual(try beach([]).activities, [.swim, .sup, .kayak, .sail, .dive, .walk, .fish, .surf])
        let p = try beach([], extra: ["acts": ["dive"], "notSurf": "Portland Bill is not a recognised surf beach."])
        XCTAssertEqual(p.activities, [.dive, .walk, .fish])
        XCTAssertEqual(p.surfLine, "Portland Bill is not a recognised surf beach.")
    }

    func testOptimumWindowPicksFewestWarnings() throws {
        let calm: [String: Any] = ["windKmh": 5 * 1.852, "windFromDeg": 270, "waveMaxM": 0.2]
        let rough: [String: Any] = ["windKmh": 25 * 1.852, "windFromDeg": 90, "waveMaxM": 1.5]
        let f = try beach([rough, calm, calm, rough])
        let w = try XCTUnwrap(f.optimumWindow(.swim, on: t0, now: t0))
        XCTAssertEqual(w.warnings, 0)
        XCTAssertEqual(w.start, t0.addingTimeInterval(3600))
        XCTAssertEqual(w.lastHour, t0.addingTimeInterval(7200))
        let line = f.optimumLine(.swim, on: t0, now: t0)
        XCTAssertEqual(line.title, "Optimum window today:")
        XCTAssertEqual(line.text, "the lowest risk of the day is **13:00 to 15:00**, with no warnings")   // Deal in winter = UTC
    }

    /// The one template (William, 30 Dec 2026): tide headline, then streams, swell, wind strength, wind direction.
    func testSeaOverviewTemplate() throws {
        func over(_ h: [String: Any]) throws -> (headline: String?, text: String) { try XCTUnwrap(try beach([h]).seaOverview(at: t0)) }
        let f = try over(["windKmh": 20 * 1.852, "windFromDeg": 90, "waveMaxM": 1.0, "wavePeriodS": 7])
        XCTAssertTrue(f.headline?.hasPrefix("The tide's ") == true, f.headline ?? "nil")
        XCTAssertEqual(f.text, "The swell is chest-high and the waves are close together, so the sea's choppy. There's a fresh breeze, blowing onto the beach, which makes it rough.")   // no streams here
        XCTAssertEqual(try over(["windKmh": 0, "windFromDeg": 90, "waveMaxM": 0.1]).text, "The swell is only ankle-high. There's no wind, so the sea's flat and calm.")
        XCTAssertEqual(try over(["windKmh": 3, "windFromDeg": 180, "waveMaxM": 0.5]).text, "The swell is knee-high. There's only light air, blowing along the beach.")
        XCTAssertEqual(try over(["windKmh": 30 * 1.852, "windFromDeg": 270, "waveMaxM": 2.4, "wavePeriodS": 13]).text,
                       "The swell is powerful and overhead, so it's a big sea. There's a near gale, blowing off the land, which tidies up the waves.")
    }

    /// Rough only from William's four causes (31 Dec 2026), each named; never "smoother" with the streams. The web's seaWords, word for word.
    func testWhatMakesTheSeaRough() {
        func say(_ F: Int, _ kn: Double, _ off: Double, _ ft: Int, _ p: Int, _ w: Forecast.Meets?, _ s: Forecast.Meets?) -> String {
            Forecast.seaWords(F: F, kn: kn, off: off, ft: ft, p: p, power: p >= 12, w: w, s: s).joined(separator: " ")
        }
        // West Bay, 31 Dec 2026: 4-6ft at 9s, 14 knots along the beach with the streams, and really rough because of the swell.
        XCTAssertEqual(say(4, 14, 80, 6, 9, .with, nil), "The swell is head-high and the waves are close together, so the sea's rough. There's a moderate breeze, blowing along the beach, the same way as the streams.")
        XCTAssertEqual(say(5, 19, 20, 3, 10, nil, nil), "The swell is waist-high. There's a fresh breeze, blowing onto the beach, which makes the sea rough.")
        XCTAssertEqual(say(5, 19, 80, 3, 10, .against, nil), "The swell is waist-high. There's a fresh breeze, blowing along the beach against the streams, so the sea turns rough.")
        XCTAssertEqual(say(2, 5, 150, 4, 10, nil, .against), "A chest-high swell is coming the other way, so they push against each other and the sea turns rough. There's just a light breeze, blowing off the land.")
        // Big, long-period swell isn't rough, and never sounds calm.
        XCTAssertEqual(say(3, 9, 80, 8, 14, nil, nil), "The swell is powerful and overhead, so it's a big sea. There's just a gentle breeze, blowing along the beach.")
    }

    /// Hidden dangers are told inside the sentence on their cause (William, 31 Dec 2026).
    func testHiddenDangers() {
        func say(_ F: Int, _ off: Double, _ ft: Int, _ p: Int, _ s: Forecast.Meets? = nil) -> String {
            Forecast.seaWords(F: F, kn: 14, off: off, ft: ft, p: p, power: p >= 12, w: nil, s: s).joined(separator: " ")
        }
        XCTAssertEqual(say(4, 150, 2, 15), "The swell is knee-high but powerful, with calm spells between sets of bigger waves. There's a moderate breeze, blowing off the land, which makes the sea look calm by the beach, but it's choppier further out and blows boards and inflatables out to sea.")
        XCTAssertFalse(say(3, 150, 2, 6).contains("inflatables"))        // gentle: nothing
        XCTAssertFalse(say(2, 80, 7, 12).contains("calm"))               // visibly a big sea
        XCTAssertFalse(say(2, 80, 4, 12, .against).contains("calm"))     // already rough
    }

    /// The body words always go with the Swell badge's largest figure.
    func testBodyHeightsFollowTheBadge() {
        let words = [1: "ankle-high", 2: "knee-high", 3: "waist-high", 4: "chest-high", 5: "shoulder-high", 6: "head-high", 7: "overhead", 9: "overhead", 10: "well overhead"]
        for cm in 1...400 {
            let x = Double(cm) / 100, n = Int(Units.waves(x).dropLast(2))!
            if let w = words[n] { XCTAssertEqual(Forecast.bodyWord(x), w, "\(x)m") }
        }
    }

    /// The same made-up hours run through the web app's own planAt and mergeWarn (app.js v=199, in node):
    /// the iPhone app must give exactly the same warnings and i lines.
    func testMatchesWebApp() throws {
        let cases: [(Activity, [String: Any], [String], [String])] = [
            (.swim, ["windKmh": 20 * 1.852, "windFromDeg": 90, "waveMaxM": 1.2, "wavePeriodS": 6, "waterC": 11, "isDay": 1],
             ["Waves up to 4ft: a risk of being knocked over, hard getting in and out; a rough sea to swim in", "Onshore wind, F5: rough and choppy, with waves breaking over your face"],
             ["Cold water, 11°C: without a wetsuit, cold water shock hits in the first minute, and arms and legs can weaken within 10 minutes (depending on the individual)"]),
            // Along the beach the wind makes the sea choppy, not rough (William, 31 Dec 2026).
            (.swim, ["windKmh": 20 * 1.852, "windFromDeg": 180, "waveMaxM": 0.2, "isDay": 1],
             ["Cross-shore wind, F5: choppy, with waves breaking over your face"],
             ["Waves up to 1ft: ankle-high at most"]),
            (.swim, ["windKmh": 5 * 1.852, "windFromDeg": 270, "waveMaxM": 0.2, "wavePeriodS": 4, "waterC": 16, "isDay": 1],
             [],
             ["Waves up to 1ft: ankle-high at most"]),
            (.swim, ["windKmh": 5 * 1.852, "windFromDeg": 270, "waveMaxM": 1.04, "isDay": 1],
             [],
             ["Waves up to 4ft: about chest-high. Be careful getting in and out: if the waves break on a steep bank there's a risk of getting knocked over"]),
            (.sup, ["windKmh": 5 * 1.852, "gustKmh": 18 * 1.852, "windFromDeg": 270, "waveMaxM": 0.3, "isDay": 1],
             ["Offshore wind, F2: it blows you out to sea and is hard to paddle back against; gusts to 18kn can knock you off balance"],
             ["Waves up to 1ft: ankle-high at most"]),
            (.walk, ["windKmh": 2, "windFromDeg": 0, "isDay": 0, "visibilityKm": 0.5, "weatherCode": 95],
             ["Thunderstorms: lightning on an open beach or headland", "Fog: you can't see or be seen", "It's dark"],
             []),
            (.dive, ["windKmh": 15 * 1.852, "windFromDeg": 200, "waveMaxM": 0.7, "wavePeriodS": 13, "waterC": 9, "uv": 7, "isDay": 1],
             ["Cold water, 9°C: divers usually wear a drysuit with hood and gloves"],
             ["Long gaps between waves (13s): powerful, with bigger sets after a calm spell", "Strong sun, UV 7: skin burns quickly", "Waves up to 3ft: surge underwater, and it stirs up the bottom", "Cross-shore wind, F4: choppy on the surface"]),
            (.kayak, ["windKmh": 12 * 1.852, "gustKmh": 26 * 1.852, "windFromDeg": 90, "waveMaxM": 1.9, "wavePeriodS": 9, "waterC": 13, "isDay": 1],
             ["Waves up to 7ft: a risk of capsizing, especially getting in and out through the breaking waves, and stronger rip currents", "Onshore wind, F4: rough and tiring; gusts to 26kn"],
             ["Cold water, 13°C: without a wetsuit, cold water shock hits in the first minute, and arms and legs can weaken within 10 minutes (depending on the individual)"]),
            (.sail, ["windKmh": 1 * 1.852, "windFromDeg": 90, "waveMaxM": 0.4, "isDay": 1, "visibilityKm": 1.5],
             [],
             ["Waves up to 2ft: about knee-high", "Very light wind: you may drift with the stream", "Poor visibility, 1.5km"]),
            (.fish, ["windKmh": 19 * 1.852, "windFromDeg": 180, "waveMaxM": 1.3, "wavePeriodS": 12, "airC": 30, "isDay": 1],
             ["Waves up to 5ft: waves can surge up the beach or wash over low rocks and ledges", "Now and then a wave can run much further up the beach, without warning"],
             ["Wind, F5: hard to cast", "Hot, 30°C: little shade on a beach"]),
            (.surf, ["windKmh": 9 * 1.852, "windFromDeg": 270, "waveMaxM": 1.5, "isDay": 1],
             [],
             ["Waves up to 5ft: about shoulder-high", "Offshore wind, F3: cleaner waves, and it pushes you away from the beach"]),
        ]
        for (a, h, warn, info) in cases {
            let c = try XCTUnwrap(try beach([h]).riskCard(a, at: t0))
            XCTAssertEqual(c.warnings.map(\.text), warn, "\(a) \(h)")
            XCTAssertEqual(c.info, info, "\(a) \(h)")
        }
    }
}

final class SurgeTests: XCTestCase {
    func testOfficialWarningPicksMostSevereInArea() throws {
        let json = #"{"items":[{"floodAreaID":"064FWC6F","severityLevel":2,"description":"Deal seafront "},{"floodAreaID":"064FWC6F","severityLevel":1,"description":"Deal seafront"},{"floodAreaID":"999X","severityLevel":1,"description":"Elsewhere"},{"floodAreaID":"064FWC7","severityLevel":3,"description":"Alert only"}]}"#
        let o = try XCTUnwrap(try Surge.official(json: Data(json.utf8), areas: ["064FWC6F", "064FWC7"]))
        XCTAssertEqual(o, Surge.Official(areaID: "064FWC6F", severity: 1, description: "Deal seafront"))
        XCTAssertEqual(Surge.warning(official: o, place: "Deal").text,
                       "The Environment Agency has a severe flood warning in force, which means danger to life (Deal seafront). There is a risk that waves and high water can come over the coast near Deal. Stay safe: don't get caught by the waves.")
        XCTAssertNil(try Surge.official(json: Data(#"{"items":[{"floodAreaID":"064FWC7","severityLevel":3,"description":"x"}]}"#.utf8), areas: ["064FWC7"]))
    }

    func testLimitsDecode() throws {
        let l = try Surge.limits(json: Data(#"{"deal": {"tide": 2.52, "wave": 1.3, "areas": ["064FWC6F"]}, "manorbier": {"tide": 3.32, "wave": 1.7, "areas": []}}"#.utf8))
        XCTAssertEqual(l["deal"]?.tide, 2.52)
        XCTAssertEqual(l["manorbier"]?.areas, [])
    }

    func testCombinationAroundHighWater() throws {
        let t0 = ISO8601DateFormatter().date(from: "2026-12-22T12:00:00Z")!
        func deal(pressure: Double, kn: Double) throws -> Forecast {
            let url = try XCTUnwrap(Bundle.module.url(forResource: "deal", withExtension: "json", subdirectory: "Fixtures"))
            var d = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
            d["seaLevelHighs"] = [["t": "2026-12-22T12:00:00Z", "heightM": 2.7]]
            d["hours"] = (-3...1).map { n -> [String: Any] in
                ["t": ISO8601DateFormatter().string(from: t0.addingTimeInterval(Double(n) * 3600)), "pressureMb": pressure,
                 "windKmh": kn * 1.852, "windFromDeg": 90, "waveSigM": 1.4] }
            return try Forecast.decode(JSONSerialization.data(withJSONObject: d))
        }
        let lim = Surge.Limits(tide: 2.52, wave: 1.3, areas: [])
        let hw = try XCTUnwrap(try deal(pressure: 995, kn: 14).surgeHighWater(lim, now: t0.addingTimeInterval(-3600)))
        XCTAssertEqual(Surge.warning(highWater: hw.t, forecast: try deal(pressure: 995, kn: 14)).text,
                       "Strong spring tides, low air pressure, big waves and an onshore wind are all coming together around high water at 12:00. There is a risk that waves and high water can come over the coast at Deal. Stay safe: don't get caught by the waves.")
        XCTAssertNil(try deal(pressure: 1005, kn: 14).surgeHighWater(lim, now: t0))   // pressure too high
        XCTAssertNil(try deal(pressure: 995, kn: 8).surgeHighWater(lim, now: t0))     // not enough onshore wind
        XCTAssertNil(try deal(pressure: 995, kn: 14).surgeHighWater(lim, now: t0.addingTimeInterval(-4 * 3600)))   // too early
    }
}

final class NearestBeachTests: XCTestCase {
    func testNearest() {
        let list = [BeachListing(key: "deal", name: "Deal", label: "Deal, Kent, UK", lat: 51.22, lon: 1.42),
                    BeachListing(key: "st-margarets-bay", name: "St Margaret's Bay", label: "St Margaret's Bay, Kent, UK", lat: 51.1511, lon: 1.3861),
                    BeachListing(key: "sandwich-bay", name: "Sandwich Bay", label: "Sandwich Bay, Kent, UK", lat: 51.2662, lon: 1.3902)]
        XCTAssertEqual(Beaches.nearest(to: 51.16, 1.39, in: list)?.key, "st-margarets-bay")   // Kingsdown
        XCTAssertEqual(Beaches.nearest(to: 51.23, 1.41, in: list)?.key, "deal")
        XCTAssertEqual(Beaches.nearest(to: 51.3, 1.36, in: list)?.key, "sandwich-bay")
    }
}

final class ClockRuleTests: XCTestCase {
    /// Dover's own clock (beaches/dover.js): turns north-east at HW-2.09h and south-west at HW+3.99h.
    func testDoverClock() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "dover", withExtension: "json", subdirectory: "Fixtures"))
        let f = try Forecast.decode(Data(contentsOf: url))
        XCTAssertEqual(f.streams?.rule, "clock")
        let hw = try XCTUnwrap(f.tides.first { $0.type == .high && $0.t > f.hours[10].t })
        let a = try XCTUnwrap(f.stream(at: hw.t.addingTimeInterval(3600)))
        XCTAssertTrue(a.towardsLeft)   // north-east after HW
        XCTAssertEqual(a.slackAt.timeIntervalSince(hw.t) / 3600, 3.99, accuracy: 0.01)
        let b = try XCTUnwrap(f.stream(at: hw.t.addingTimeInterval(5 * 3600)))
        XCTAssertFalse(b.towardsLeft)  // south-west
    }
}
