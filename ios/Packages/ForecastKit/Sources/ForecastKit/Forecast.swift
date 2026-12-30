import Foundation

/// One beach's forecast, exactly as the data server writes it (`server/build_forecast.py`, schema 1).
/// Times are UTC; show them in the beach's `timeZone` with `Units.clock`.
public struct Forecast: Codable, Sendable, Equatable {
    public static let schemaVersion = 1

    public let schema: Int
    public let beach: String
    public let name: String
    public let area: String
    /// "Deal, Kent, UK": name, county (or nearest equivalent, e.g. a US state), country code (William, 23 Dec 2026).
    /// Use it wherever people search for or pick a place. Optional: files from before 23 Dec 2026 lack it.
    public let label: String?
    public let timeZone: String
    /// Compass bearing you look along out to sea (Deal faces 90°, east).
    public let facesDeg: Double
    /// Where the beach is (optional: files from before 23 Dec 2026 lack it).
    public let lat: Double?
    public let lon: Double?
    /// nil where there are no tidal streams worth showing (Llançà).
    public let streams: StreamSides?
    /// "chart datum" (heights as in tide tables) or "model mean sea level" (small-tide beaches).
    public let levelDatum: String
    public let generatedAt: Date
    /// Sources the server could not reach on its last run ("weather", "marine", "tide", "streams", "waves").
    public let missing: [String]
    public let tidesSource: String
    /// Emergency wording for the beach's country: "call 999 and ask for the Coastguard" (UK), "call 112" (Spain),
    /// "call 911 and ask for the Coast Guard" (USA). Optional: older files lack it.
    public let emergency: String?
    /// "imperial" or "metric" from the beach's entry (beaches/<key>.js `units`); missing = imperial for US beaches only.
    public let units: String?
    public var imperial: Bool { units.map { $0 == "imperial" } ?? (label.map { $0.hasSuffix(", USA") || $0.hasSuffix(", US") } ?? false) }
    /// Why no tidal streams are shown at a beach without them (Dunnet Bay, Lerwick; web app noStreams). Optional.
    public let noStreams: String?
    /// A stream runs here but its times aren't confirmed: say so, with no direction or slack time (web UNSURE). Optional.
    public let streamsUnsure: Bool?
    /// Risk Awareness inputs (web app v=199). All optional: older files lack them.
    /// A real tide here (false at Llançà, where it moves only a few centimetres).
    public let bigTide: Bool?
    /// Surf rip currents happen here (web app RIP_BEACH).
    public let rip: Bool?
    /// The activities offered here, in order (Portland: ["dive"]); nil = all. Walking and fishing are always added.
    public let acts: [String]?
    /// A note shown under the Risk Awareness card (Portland).
    public let actsNote: String?
    /// What the Surfing tab says (no beach has surf reports yet).
    public let notSurf: String?
    public let tides: [TideTurn]
    /// Open-Meteo high waters above mean sea level, for the Flood Tide (storm surge) check. Optional: older files lack it.
    public let seaLevelHighs: [SeaLevelHigh]?
    public let tidalCoefficient: [DailyCoefficient]
    public let hours: [HourlyConditions]
    /// Attribution lines the data licences require. Show them in the app.
    public let credits: [String]

    /// "In an emergency call 999 and ask for the Coastguard."
    public var emergencyLine: String { "In an emergency \(emergency ?? "call 999 and ask for the Coastguard")." }

    /// The beach's own web address (web app v=182): tidalcompass.github.io/tidal-compass-<beach>/. Use it for links and sharing.
    public var webURL: URL { URL(string: "https://tidalcompass.github.io/tidal-compass-\(beach)/")! }

    public var zone: TimeZone { TimeZone(identifier: timeZone) ?? TimeZone(identifier: "Europe/London")! }
}

public struct StreamSides: Codable, Sendable, Equatable {
    /// Direction the stream runs when it flows to your left as you look out to sea ("north" at Deal).
    public let left: String
    public let right: String
    /// Top speed at strong springs, m/s (Deal 0.9 m/s, about 1.8 kn).
    public let fullMs: Double
    /// The beach's local stream rule, which wins over the model's direction ("deal"), or nil.
    public let rule: String?
    /// rule "clock": [hours after high water when it turns to your left, and to your right] (web BEACH.clock, e.g. Dover [-2.09, 3.99]).
    public let clock: [Double]?
    /// How well the slack water times have been checked here (web app slackNote), shown in Data & safety. Optional.
    public let note: String?
}

public struct TideTurn: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable { case high, low }
    public let t: Date
    public let heightM: Double
    public let type: Kind
}

public struct SeaLevelHigh: Codable, Sendable, Equatable {
    public let t: Date
    /// Metres above mean sea level (not chart datum).
    public let heightM: Double
}

public struct DailyCoefficient: Codable, Sendable, Equatable {
    /// Local date, "2026-12-21".
    public let date: String
    /// 20 (weakest neaps) to 120 (strongest springs). Never shown as a number in the app.
    public let value: Int
}

public struct HourlyConditions: Codable, Sendable, Equatable {
    public let t: Date
    public let levelM: Double?
    /// Along-shore stream, m/s; + = towards `StreamSides.left`.
    public let streamMs: Double?
    /// Largest wave someone will meet (Met Office VCMX). Always show this one, with the significant height and the period (`swellSize`).
    public let waveMaxM: Double?
    public let waveSigM: Double?
    public let wavePeriodS: Double?
    public let waveFromDeg: Double?
    public let swellM: Double?
    /// "metoffice", "openmeteo" (fallback, 1.8 x total sea) or nil.
    public let waveSource: String?
    public let airC: Double?
    public let weatherCode: Double?
    public let isDay: Double?
    public let windKmh: Double?
    public let gustKmh: Double?
    public let windFromDeg: Double?
    public let uv: Double?
    public let pressureMb: Double?
    public let visibilityKm: Double?
    /// The Weather pop-up (30 Dec 2026): feels-like temperature, rain in the hour (melted, for snow), chance of rain,
    /// cloud cover and humidity in %. Optional: files from before then lack them.
    public let feelsC: Double?
    public let rainMm: Double?
    public let rainChance: Double?
    public let cloudPct: Double?
    public let humidityPct: Double?
    public let waterC: Double?

    /// "2-3ft": the significant wave height official forecasts give, then the largest. nil without a wave forecast.
    public var swellSize: String? { waveMaxM.map { Units.swellRange(maxM: $0, sigM: waveSigM) } }
}

public extension Forecast {
    static func decode(_ data: Data) throws -> Forecast {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        let f = try d.decode(Forecast.self, from: data)
        guard f.schema == schemaVersion else { throw ForecastError.unsupportedSchema(f.schema) }
        return f
    }

    func encoded() throws -> Data {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return try e.encode(self)
    }
}

public enum ForecastError: Error, Equatable {
    case unsupportedSchema(Int)
    case http(Int)
}
