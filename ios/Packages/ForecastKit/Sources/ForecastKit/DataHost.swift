import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Where the app's own data files come from (31 Dec 2026). First our own address, which stays the same if the host behind it
/// changes; then the same files on GitHub, so a fault at one of them doesn't leave people without a forecast.
/// Same folders on both: v1/ (forecasts, countries.json), flood/ (tiles, surge.json), water/ (scotland.json).
public enum DataHost {
    public static let own = URL(string: "https://data.tidalcompass.com/")!
    /// Seconds to wait for our own address before trying GitHub.
    static let patience: TimeInterval = 8

    /// One request: the body and the HTTP status. Tests swap in their own.
    public typealias Load = @Sendable (URLRequest) async throws -> (Data, Int)
    public static let network: Load = { r in
        let (d, resp) = try await URLSession.shared.data(for: r)
        return (d, (resp as? HTTPURLResponse)?.statusCode ?? 0)
    }

    static func ownRequest(_ path: String) -> URLRequest { URLRequest(url: own.appendingPathComponent(path), timeoutInterval: patience) }

    /// The same file on GitHub.
    static func backupRequest(_ path: String) -> URLRequest {
        let raw = "https://raw.githubusercontent.com/tidalcompass/tidal-compass-deal/"
        let base = path.hasPrefix("flood/") ? "https://tidalcompass.github.io/tidal-compass-deal/"
            : path.hasPrefix("water/") ? raw + "water-live/" : raw + "forecast-data/"
        return URLRequest(url: URL(string: base)!.appendingPathComponent(path.hasPrefix("water/") ? String(path.dropFirst(6)) : path), timeoutInterval: 20)
    }

    /// A JSON file ("flood/surge.json") with its status. Anything but a real JSON file at our own address, a 404 included,
    /// is asked again at GitHub, so a 404 here means that neither has it. A copy that isn't `fresh` is used only when GitHub
    /// has nothing better. Throws when neither can be reached.
    public static func file(_ path: String, fresh: (Data) -> Bool = { _ in true }, load: Load = network) async throws -> (Data, Int) {
        var old: (Data, Int)?
        if let (d, s) = try? await load(ownRequest(path)), s == 200, (try? JSONSerialization.jsonObject(with: d)) != nil {
            if fresh(d) { return (d, s) }
            old = (d, s)
        }
        do {
            let b = try await load(backupRequest(path))
            return b.1 == 200 ? b : old ?? b
        } catch {
            if let old { return old }
            throw error
        }
    }

    /// Scotland's overflow reports are copied every hour: "updated" (milliseconds) older than 4 hours means the copying has stopped.
    public static func freshScotland(_ d: Data) -> Bool {
        guard let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let u = (j["updated"] as? NSNumber)?.doubleValue else { return false }
        return Date().timeIntervalSince1970 - u / 1000 < 4 * 3600
    }
}
