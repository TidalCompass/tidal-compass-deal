import Foundation

/// A beach's map, exported from the web app (ios/tools/export_maps.py -> App/Maps.json). Every 3D forecast shows it
/// (William, 23 Dec 2026). Coordinates are metres from where you stand: x to your right, y towards the land, so the sea is
/// at the top and "up" is the way the beach faces. Map data © OpenStreetMap contributors (ODbL), via Overture Maps.
public struct BeachMap: Decodable, Sendable {
    /// Width shown, metres.
    public let w: Double
    /// Share of the strip above where you stand (the sea).
    public let up: Double
    /// Land, beaches and pier as SVG paths (M, L, Z only).
    public let d: String
    public let b: String
    public let pier: String?
    public let lm: [Landmark]?

    public struct Landmark: Decodable, Sendable {
        public let x: Double
        public let y: Double
        public let name: String
        public let kind: String
        /// "l" / "r": label to that side; nil = below on land, beside at sea.
        public let side: String?

        public init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer()
            x = try c.decode(Double.self); y = try c.decode(Double.self)
            name = try c.decode(String.self); kind = try c.decode(String.self)
            side = c.isAtEnd ? nil : try c.decodeIfPresent(String.self)
        }
    }

    /// All beaches' maps from Maps.json, by beach key.
    public static func all(from data: Data) throws -> [String: BeachMap] {
        try JSONDecoder().decode([String: BeachMap].self, from: data)
    }

    /// The rings of an M/L/Z path, as points.
    public static func rings(_ path: String) -> [[(x: Double, y: Double)]] {
        var out: [[(x: Double, y: Double)]] = [], cur: [(x: Double, y: Double)] = []
        let scanner = Scanner(string: path)
        scanner.charactersToBeSkipped = CharacterSet(charactersIn: " ,\n")
        while !scanner.isAtEnd {
            if let cmd = scanner.scanCharacter() {
                switch cmd {
                case "M":
                    if !cur.isEmpty { out.append(cur) }
                    cur = []
                    if let x = scanner.scanDouble(), let y = scanner.scanDouble() { cur.append((x, y)) }
                case "L":
                    if let x = scanner.scanDouble(), let y = scanner.scanDouble() { cur.append((x, y)) }
                case "Z", "z":
                    if !cur.isEmpty { out.append(cur) }
                    cur = []
                default:
                    break
                }
            }
        }
        if !cur.isEmpty { out.append(cur) }
        return out
    }
}
