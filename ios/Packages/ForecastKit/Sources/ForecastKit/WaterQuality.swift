import Foundation

/// Water quality (web v=200+, William, 24 Dec 2026; rulebook Q1-Q8). Two separate things, never mixed:
/// (1) the official yearly rating, always shown with its year, from samples taken in the bathing season;
/// (2) live storm overflow reports from the water company, all year (or, in North Carolina, the state's swimming advisories).
/// Neither is a measurement of today's water, and the pop-up says so. A neighbour's rating is only ever shown under its own name.
public enum WaterQuality {
    // The match (web wqMatch): own = sampling point within 500m, or within 1.5km sharing part of the name, or within 3.5km with
    // the same name; near = otherwise the closest rated beach within 10km, always under its own name; none = nothing within 10km.
    public static let ownKm = 0.5, nameKm = 1.5, sameKm = 3.5, nearKm = 10.0
    /// Overflows within 3km; a release that ended under 48 hours ago still counts (William agreed both, 24 Dec 2026).
    public static let overflowKm = 3.0
    public static let recent: TimeInterval = 48 * 3600, stuck: TimeInterval = 3 * 86400, old: TimeInterval = 6 * 3600

    public struct Source: Sendable, Equatable { public let name: String; public let url: String; public let year: Int }
    public struct Site: Sendable, Equatable {
        public let at: String; public let lat: Double; public let lon: Double; public let rating: String; public let source: String; public let company: String?
    }
    public struct Ratings: Decodable, Sendable {
        public let sources: [String: Source]
        public let sites: [Site]
        enum K: String, CodingKey { case sources, sites }
        public init(from d: Decoder) throws {
            let c = try d.container(keyedBy: K.self)
            var src: [String: Source] = [:]
            for (k, v) in try c.decode([String: [Either]].self, forKey: .sources) where v.count >= 3 {
                src[k] = Source(name: v[0].s ?? "", url: v[1].s ?? "", year: Int(v[2].n ?? 0))
            }
            sources = src
            sites = try c.decode([[Either]].self, forKey: .sites).compactMap { a in
                guard a.count >= 5, let at = a[0].s, let la = a[1].n, let lo = a[2].n, let r = a[3].s, let w = a[4].s else { return nil }
                return Site(at: at, lat: la, lon: lo, rating: r, source: w, company: a.count > 5 ? a[5].s : nil)
            }
        }
        struct Either: Decodable {
            let s: String?; let n: Double?
            init(from d: Decoder) throws {
                let c = try d.singleValueContainer()
                if c.decodeNil() { s = nil; n = nil } else if let x = try? c.decode(Double.self) { n = x; s = nil } else { s = try? c.decode(String.self); n = nil }
            }
        }
    }

    /// A rated beach at a distance from this one.
    public struct Rated: Sendable, Equatable { public let at: String; public let rating: String; public let year: Int; public let km: Double; public let source: Source }
    public struct Match: Sendable, Equatable {
        /// This beach's own rating, or nil.
        public let own: Rated?
        /// The nearest rated beach within 10km when this one has none: always under its own name.
        public let near: Rated?
        /// Whose storm overflow feed covers this coast ("southern", "scottish"...), or nil.
        public let company: String?
        /// The US has no yearly rating; North Carolina's advisories instead.
        public let us: Bool
        public let usSource: Source?
        public let source: Source?
        /// How full the test tube is: one colour, so it never reads as a safe/unsafe light.
        public var level: Double? { ["Excellent": 1, "Good": 0.75, "Sufficient": 0.5, "Poor": 0.25][own?.rating ?? near?.rating ?? ""] }
    }

    /// Per beach, only what the match can't know (web WQ_SET).
    static func setting(_ key: String) -> (lat: Double?, lon: Double?, own: String?, company: String?, us: Source?) {
        switch key {
        case "deal": return (nil, 1.404, nil, nil, nil)   // Deal's forecast point is about 1km out at sea: measure from the beach
        case "dunnet-bay": return (nil, nil, "Dunnet", nil, nil)   // the same beach, 1.5km along
        case "lerwick": return (nil, nil, nil, "scottish", nil)
        case "wrightsville": return (nil, nil, nil, nil, Source(name: "North Carolina Recreational Water Quality Program", url: "https://www.deq.nc.gov/recreational-water-quality", year: 0))
        default: return (nil, nil, nil, nil, nil)
        }
    }

    /// Where distances are measured from for this beach.
    public static func point(key: String, lat: Double, lon: Double) -> (lat: Double, lon: Double) {
        let s = setting(key); return (s.lat ?? lat, s.lon ?? lon)
    }

    public static func km(from o: (lat: Double, lon: Double), _ la: Double, _ lo: Double) -> Double {
        hypot((la - o.lat) * 111.2, (lo - o.lon) * 111.2 * cos(o.lat * .pi / 180))
    }

    private static let plain: Set<String> = Set("beach beaches sands sand strand north south east west central town harbour port bay point castle front street saint little great head pier main shore promenade sea the".split(separator: " ").map(String.init))
    static func words(_ t: String) -> Set<String> {
        let s = t.lowercased().folding(options: .diacriticInsensitive, locale: nil).replacingOccurrences(of: "-", with: " ")
        let kept = String(s.unicodeScalars.filter { ("a"..."z").contains(Character($0)) || $0 == " " })
        return Set(kept.split(separator: " ").map(String.init).filter { $0.count > 2 && !plain.contains($0) })
    }

    public static func match(key: String, name: String, lat: Double, lon: Double, ratings: Ratings) -> Match? {
        let set = setting(key), o = point(key: key, lat: lat, lon: lon)
        if let us = set.us { return Match(own: nil, near: nil, company: nil, us: true, usSource: us, source: us) }
        let L = ratings.sites.compactMap { s -> Rated? in
            guard let src = ratings.sources[s.source] else { return nil }
            return Rated(at: s.at, rating: s.rating, year: src.year, km: km(from: o, s.lat, s.lon), source: src)
        }.enumerated().sorted { $0.element.km < $1.element.km || ($0.element.km == $1.element.km && $0.offset < $1.offset) }.map(\.element)
        let co = Dictionary(ratings.sites.map { ($0.at, $0.company) }, uniquingKeysWith: { a, _ in a })
        guard let s = L.first else { return nil }
        let here = words(name.components(separatedBy: ",")[0])
        func named(_ x: Rated) -> Bool { !words(x.at).isDisjoint(with: here) }
        func same(_ x: Rated) -> Bool { let w = words(x.at); return !here.isEmpty && w.count == here.count && w.isSubset(of: here) }
        let own = set.own.flatMap { n in L.first { $0.at == n } } ?? (s.km <= ownKm ? s : L.first { ($0.km <= nameKm && named($0)) || ($0.km <= sameKm && same($0)) })
        let sCo = co[s.at] ?? nil
        let company = set.company ?? (s.km <= (sCo == "scottish" ? 150 : 60) ? sCo : nil)   // Scottish Water also covers the islands
        if let own { return Match(own: own, near: nil, company: company, us: false, usSource: nil, source: own.source) }
        return Match(own: nil, near: s.km <= nearKm ? s : nil, company: company, us: false, usSource: nil, source: s.source)
    }

    /// Live storm overflow feeds: each company's own near real-time "Storm Overflow Activity" service (CC BY 4.0).
    /// Not here: Welsh Water (its feed states no licence). Scottish Water's is a copy saved hourly by a GitHub job.
    public static let feeds: [String: (name: String, url: String?)] = [
        "southern": ("Southern Water", "https://services-eu1.arcgis.com/6qJmARkS2dt2IjVA/arcgis/rest/services/SouthernWater_StormOverflowActivity_PROD_view/FeatureServer/0"),
        "southwest": ("South West Water", "https://services-eu1.arcgis.com/OMdMOtfhATJPcHe3/arcgis/rest/services/NEH_outlets_PROD/FeatureServer/0"),
        "wessex": ("Wessex Water", "https://services.arcgis.com/3SZ6e0uCvPROr4mS/arcgis/rest/services/Wessex_Water_Storm_Overflow_Activity/FeatureServer/0"),
        "united": ("United Utilities", "https://services5.arcgis.com/5eoLvR0f8HKb7HWP/arcgis/rest/services/United_Utilities_Storm_Overflow_Activity/FeatureServer/0"),
        "northumbrian": ("Northumbrian Water", "https://services-eu1.arcgis.com/MSNNjkZ51iVh8yBj/arcgis/rest/services/Northumbrian_Water_Storm_Overflow_Activity_2_view/FeatureServer/0"),
        "yorkshire": ("Yorkshire Water", "https://services-eu1.arcgis.com/1WqkK5cDKUbF0CkH/arcgis/rest/services/Yorkshire_Water_Storm_Overflow_Activity/FeatureServer/0"),
        "anglian": ("Anglian Water", "https://services3.arcgis.com/VCOY1atHWVcDlvlJ/arcgis/rest/services/stream_service_outfall_locations_view/FeatureServer/0"),
        "scottish": ("Scottish Water", nil)]
    public static let scotlandCopy = "https://raw.githubusercontent.com/TidalCompass/tidal-compass-deal/water-live/scotland.json"
    public static let northCarolina = "https://services2.arcgis.com/kCu40SDxsCGcuUWO/arcgis/rest/services/PUBLICVIEWRecreationWaterQualityDatabase/FeatureServer/"
    public static let other: [String: (name: String, url: String)] = ["welsh": ("Welsh Water", "https://corporate.dwrcymru.com/en/community/environment/storm-overflow-map")]

    public enum State: String, Sendable { case now, recent, none, offline, unsure }
    public struct Overflow: Sendable, Equatable {
        public let status: Int?; public let since: Date?; public let start: Date?; public let end: Date?; public let updated: Date?; public let km: Double
        public init(status: Int?, since: Date? = nil, start: Date?, end: Date?, updated: Date?, km: Double) {
            self.status = status; self.since = since; self.start = start; self.end = end; self.updated = updated; self.km = km
        }
        /// In the words we may use. An old, un-updated "releasing" isn't trusted: Brighton's said so for months (24 Dec 2026).
        public func state(_ now: Date) -> State {
            if status == 1 {
                let began = start ?? since ?? .distantPast
                return now.timeIntervalSince(began) > stuck && now.timeIntervalSince(updated ?? .distantPast) > 86400 ? .unsure : .now
            }
            if status == 0 { if let e = end, e <= now + 3600, now.timeIntervalSince(e) < recent { return .recent }; return .none }
            return .offline
        }
    }
    public struct TestPoint: Sendable, Equatable { public let on: Bool; public let status: String; public let km: Double
        public init(on: Bool, status: String, km: Double) { self.on = on; self.status = status; self.km = km } }

    public enum Live: Sendable, Equatable {
        case releases(at: Date, list: [Overflow])
        case advisories(at: Date, tested: Date?, points: [TestPoint])
        case failed(at: Date)
        public var at: Date { switch self { case .releases(let a, _), .advisories(let a, _, _), .failed(let a): return a } }
        /// Amber dot on the tube: a release nearby in the last 48 hours, or a swimming advisory.
        public var alert: Bool {
            switch self {
            case .releases(let at, let l): return l.contains { [.now, .recent].contains($0.state(at)) }
            case .advisories(_, _, let p): return p.contains(where: \.on)
            case .failed: return false
            }
        }
    }

    static let dayFmt: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "EEE d MMM"; return f }()
    static let clockFmt: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "HH:mm"; return f }()
    static let dateFmt: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "EEEE d MMMM"; return f }()
    public static func when(_ d: Date, _ tz: TimeZone) -> String { dayFmt.timeZone = tz; clockFmt.timeZone = tz; return "\(dayFmt.string(from: d)), \(clockFmt.string(from: d))" }
    public static func clock(_ d: Date, _ tz: TimeZone) -> String { clockFmt.timeZone = tz; return clockFmt.string(from: d) }
    public static func kmWords(_ k: Double) -> String { k < 0.5 ? "less than 500m away" : "about \(String(format: "%.1f", k))km away" }

    /// The Risk Awareness line (web wqRisk, rulebook Q5), the same words for every activity and beach: a release nearby that is
    /// running, or ended under 48 hours before the time shown; an official swimming advisory; or this beach's own rating Poor.
    /// A neighbour's rating, no rating, Good or Sufficient never makes a warning.
    public static func risk(at T: Date, match m: Match?, live: Live?, now: Date = Date(), timeZone tz: TimeZone) -> String? {
        guard let m else { return nil }
        let poor = m.own?.rating == "Poor" ? "rated Poor in \(m.own!.year) (\(m.own!.at))" : nil, ill = "germs in the water can make you ill"
        var line: String?
        switch live {
        case .releases(let at, let list)?:
            let ahead = T.timeIntervalSince(now) > 3600
            if let on = list.first(where: { $0.state(at) == .now && T >= ($0.start ?? $0.since ?? .distantPast) && T.timeIntervalSince(at) < recent }) {
                line = "Sewage \(ahead ? "was " : "")being released \(kmWords(on.km)) (storm overflow, reported \(ahead ? when(at, tz) : clock(at, tz)))"
            } else if let past = list.filter({ $0.state(at) == .recent && $0.end != nil && T >= ($0.start ?? $0.end!) && T.timeIntervalSince($0.end!) < recent })
                        .sorted(by: { $0.end! > $1.end! }).first {
                line = "Sewage released \(kmWords(past.km)) until \(when(past.end!, tz)) (storm overflow)"
            }
        case .advisories(_, _, let points)?:
            if let p = points.first(where: \.on), T >= now - 86400 { line = "Swimming advisory from the state for bacteria in the water, \(kmWords(p.km))" }
        default: break
        }
        if let line { return "\(line): \(ill)" + (poor.map { "; the water here was also \($0)" } ?? "") }
        return poor.map { "Water quality \($0): a higher risk of getting ill" }
    }
}
