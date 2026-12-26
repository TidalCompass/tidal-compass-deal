import Foundation

// Flood Tide: storm surge (William, 24 Dec 2026; rulebook T6). Ported from the web app v=208 (app.js surgeWarn, surgeOfficial,
// surgeTide; limits in flood/surge.json, see flood/README.md). UK beaches only. Shown for the selected beach when either
//   1. an Environment Agency flood warning or severe flood warning (not a flood alert) is in force in one of the beach's areas, or
//   2. from 3 hours before high water to 2 hours after, all four line up: high water at or above `tide` (Open-Meteo, m above mean
//      sea), air pressure under 1000mb at some point in the 3 hours before, typical waves at or above `wave` in the hour either side,
//      and an average of 11kn or more of wind straight onto the shore over those 3 hours.
// The official warning leads (the combination catches only 16% of official warning days in the 2015-2026 test).

public enum Surge {
    public static let name = "Storm Surge"   // called Flood Tide until 26 Dec 2026 (William: too like Rising Tide)
    /// Data credit the Environment Agency licence needs (web SURGE_CREDIT).
    public static let credit = "Storm Surge uses Environment Agency flood and river level data from the real-time data API (Beta)."
    public static let officialURL = URL(string: "https://environment.data.gov.uk/flood-monitoring/id/floods?min-severity=2")!
    static let maxMb = 1000.0, minOnshoreKn = 11.0, before: TimeInterval = 3 * 3600, after: TimeInterval = 2 * 3600

    /// One beach's limits from flood/surge.json.
    public struct Limits: Codable, Sendable, Equatable {
        public let tide: Double?
        public let wave: Double?
        public let areas: [String]
    }

    public static func limits(json: Data) throws -> [String: Limits] { try JSONDecoder().decode([String: Limits].self, from: json) }

    /// An Environment Agency warning in force (severity 1 = severe flood warning, 2 = flood warning).
    public struct Official: Sendable, Equatable {
        public let areaID: String
        public let severity: Int
        public let description: String
    }

    /// The most severe warning in force in any of `areas`, from the EA /id/floods response.
    public static func official(json: Data, areas: [String]) throws -> Official? {
        struct Item: Decodable { let floodAreaID: String; let severityLevel: Int; let description: String? }
        struct Page: Decodable { let items: [Item] }
        return try JSONDecoder().decode(Page.self, from: json).items
            .filter { $0.severityLevel <= 2 && areas.contains($0.floodAreaID) }
            .min { $0.severityLevel < $1.severityLevel }
            .map { Official(areaID: $0.floodAreaID, severity: $0.severityLevel, description: ($0.description ?? "").trimmingCharacters(in: .whitespacesAndNewlines)) }
    }

    /// The warning's words and an id; once closed, the same id stays quiet for `quiet` (web: 12 hours for an official warning
    /// unless it becomes a severe one, else the rest of that high water, 7 hours).
    public struct Warning: Sendable, Equatable {
        public let id: String
        public let text: String
        public let quiet: TimeInterval
    }

    static func risk(_ place: String, near: Bool) -> String {
        "There is a risk that waves and high water can come over the coast \(near ? "near" : "at") \(place). Stay safe: don't get caught by the waves."
    }

    public static func warning(official o: Official, place: String) -> Warning {
        Warning(id: "\(o.areaID)-\(o.severity)",
                text: "The Environment Agency has a \(o.severity == 1 ? "severe flood warning in force, which means danger to life" : "flood warning in force") (\(o.description)). \(risk(place, near: true))",
                quiet: 12 * 3600)
    }

    public static func warning(highWater t: Date, forecast f: Forecast) -> Warning {
        Warning(id: "hw",
                text: "Strong spring tides, low air pressure, big waves and an onshore wind are all coming together around high water at \(Units.clock(t, in: f.zone)). \(risk(f.name, near: false))",
                quiet: 7 * 3600)
    }
}

public extension Forecast {
    /// The high water whose four conditions all line up right now (within 3h before to 2h after it), or nil (web surgeTide).
    func surgeHighWater(_ lim: Surge.Limits, now: Date = Date()) -> SeaLevelHigh? {
        guard let hw = seaLevelHighs?.first(where: { now >= $0.t.addingTimeInterval(-Surge.before) && now <= $0.t.addingTimeInterval(Surge.after) }),
              let tide = lim.tide, let wave = lim.wave, tide > 0, wave > 0, hw.heightM >= tide else { return nil }
        let run = [3, 2, 1, 0].compactMap { conditions(at: hw.t.addingTimeInterval(-Double($0) * 3600)) }
        let near = [-1, 0, 1].compactMap { conditions(at: hw.t.addingTimeInterval(Double($0) * 3600)) }
        let p = run.compactMap(\.pressureMb)
        let on = run.compactMap { h -> Double? in
            guard let k = h.windKmh, let from = h.windFromDeg else { return nil }
            return k / 1.852 * cos((from - facesDeg) * .pi / 180)   // knots straight onto the shore
        }
        let hs = near.compactMap(\.waveSigM)
        guard let pMin = p.min(), !on.isEmpty, let hsMax = hs.max() else { return nil }
        return pMin < Surge.maxMb && on.reduce(0, +) / Double(on.count) >= Surge.minOnshoreKn && hsMax >= wave ? hw : nil
    }
}
