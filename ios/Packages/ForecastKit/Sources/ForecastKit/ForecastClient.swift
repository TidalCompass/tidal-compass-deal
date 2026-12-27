import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Fetches beach forecasts from the data server and keeps the last good copy on disk,
/// in the App Group container so the widgets can read what the app downloaded (and the other way round).
public struct ForecastClient: Sendable {
    /// Beta host: files published by the "Forecast data" GitHub Action. Move to a proper host before the paid launch.
    public static let betaBaseURL = URL(string: "https://raw.githubusercontent.com/tidalcompass/tidal-compass-deal/forecast-data/v1/")!
    public static let appGroup = "group.com.tidalcompass.beachforecast"

    public let baseURL: URL
    public let cacheFolder: URL?

    public init(baseURL: URL = ForecastClient.betaBaseURL, cacheFolder: URL? = ForecastClient.sharedCacheFolder()) {
        self.baseURL = baseURL
        self.cacheFolder = cacheFolder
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
        let (data, response) = try await URLSession.shared.data(from: baseURL.appendingPathComponent("\(beach).json"))
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { throw ForecastError.http(http.statusCode) }
        let f = try Forecast.decode(data)
        save(data, beach: beach)
        return f
    }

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
