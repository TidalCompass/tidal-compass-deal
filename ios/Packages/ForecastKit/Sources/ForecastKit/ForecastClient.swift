import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Fetches beach forecasts from the data server and keeps the last good copy on disk,
/// in the App Group container so the widgets can read what the app downloaded (and the other way round).
public struct ForecastClient: Sendable {
    public static let appGroup = "group.com.tidalcompass.beachforecast"

    /// The files are refreshed every hour. Older than this at our own address means its updates have stopped, so GitHub is asked too.
    static let staleAfter: TimeInterval = 4 * 3600

    public let cacheFolder: URL?
    private let load: DataHost.Load

    public init(cacheFolder: URL? = ForecastClient.sharedCacheFolder(), load: @escaping DataHost.Load = DataHost.network) {
        self.cacheFolder = cacheFolder
        self.load = load
    }

    /// Latest forecast for a beach ("deal"). Falls back to the cached copy when offline (widgets).
    public func forecast(for beach: String) async throws -> Forecast {
        do { return try await fetch(beach) } catch {
            if let cached = cached(beach) { return cached }
            throw error
        }
    }

    /// Latest forecast from the server, saved for next time; throws when it can't be reached (no saved-copy fallback,
    /// so the app can say it is showing a saved copy).
    public func fetch(_ beach: String) async throws -> Forecast {
        let path = "v1/\(beach).json"
        let own = try? await get(DataHost.ownRequest(path))
        if let own, Date().timeIntervalSince(own.1.generatedAt) < Self.staleAfter { return keep(own, beach) }
        do {
            let backup = try await get(DataHost.backupRequest(path))
            if let own, own.1.generatedAt >= backup.1.generatedAt { return keep(own, beach) }
            return keep(backup, beach)
        } catch {
            if let own { return keep(own, beach) }
            throw error
        }
    }

    private func get(_ request: URLRequest) async throws -> (Data, Forecast) {
        let (data, status) = try await load(request)
        if status != 200 { throw ForecastError.http(status) }
        return (data, try Forecast.decode(data))
    }

    private func keep(_ got: (Data, Forecast), _ beach: String) -> Forecast { save(got.0, beach: beach); return got.1 }

    public func cached(_ beach: String) -> Forecast? {
        guard let url = cacheURL(beach), let data = try? Data(contentsOf: url) else { return nil }
        return try? Forecast.decode(data)
    }

    private func save(_ data: Data, beach: String) {
        guard let url = cacheURL(beach) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }

    private func cacheURL(_ beach: String) -> URL? { cacheFolder?.appendingPathComponent("forecast-\(beach).json") }

    public static func sharedCacheFolder() -> URL? {
        #if canImport(Darwin)
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) {
            return group.appendingPathComponent("Forecasts", isDirectory: true)
        }
        #endif
        return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Forecasts", isDirectory: true)
    }
}
