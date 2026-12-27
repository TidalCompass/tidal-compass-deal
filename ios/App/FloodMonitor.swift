import Foundation
import CoreLocation
import UserNotifications
import UIKit
import ForecastKit

/// Rising Tide alerts with the app closed (William, 23 Dec 2026; rulebook T5).
///
/// iOS lets an app watch at most 20 areas at once, but there are thousands of bays and cliff stretches. So:
/// - the 19 nearest place spots are watched as 700m circles (600m seaward of the high water line + some slack),
/// - the 20th circle surrounds the phone; leaving it (or a significant location change) re-picks the nearest 19.
/// On entering a place: if the tide there is rising (low water to high water), a "Warning Flood Tide" notification now;
/// if it's falling, one is timed for the next low water and cancelled if the phone leaves first.
/// Needs "Always" location for iOS to wake the app. Location stays on the phone; only a spot rounded to about 1.5km
/// is sent to the Met Office model (Copernicus) to read the tide there.
final class FloodMonitor: NSObject, CLLocationManagerDelegate {
    static let shared = FloodMonitor()
    static let enabledKey = "floodAlerts"
    static let tilesURL = URL(string: "https://tidalcompass.github.io/tidal-compass-deal/flood/")!

    /// Called on the main thread when the full-screen warning should show (app open, or a notification tapped).
    var onWarning: (() -> Void)?

    private let manager = CLLocationManager()
    private let tide = FloodTideClient()
    private var tiles: [String: FloodTile] = [:]   // only touched on the main actor (a crash on 27 Dec came from two location updates at once)
    private var lastWarned: [(lat: Double, lon: Double, at: Date)] = []   // one rising tide warns once within 1km
    private let placeRadius: CLLocationDistance = 700
    private let refreshID = "flood-refresh"

    var enabled: Bool { UserDefaults.standard.bool(forKey: Self.enabledKey) }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.allowsBackgroundLocationUpdates = false   // region monitoring and significant changes need no background mode
    }

    /// Call at launch: resumes watching if the person turned alerts on.
    func resume() { if enabled { startWatching() } }

    /// The person turned alerts on: ask for notifications, then location ("While Using" first, then "Always").
    func turnOn() {
        UserDefaults.standard.set(true, forKey: Self.enabledKey)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() } else { startWatching() }
    }

    func turnOff() {
        UserDefaults.standard.set(false, forKey: Self.enabledKey)
        manager.stopMonitoringSignificantLocationChanges()
        manager.stopUpdatingLocation()
        for r in manager.monitoredRegions { manager.stopMonitoring(for: r) }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: pendingIDs())
    }

    private func startWatching() {
        switch manager.authorizationStatus {
        case .authorizedAlways:
            manager.startMonitoringSignificantLocationChanges()
            manager.requestLocation()
        case .authorizedWhenInUse:
            manager.requestAlwaysAuthorization()   // iOS asks once; without it, alerts only work with the app open
            manager.requestLocation()
        default:
            break
        }
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { if enabled { startWatching() } }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard enabled, let loc = locations.last else { return }
        background { done in
            Task {
                await self.rewatch(around: loc)
                await self.checkNow(at: loc)
                done()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard enabled, let r = region as? CLCircularRegion, r.identifier != refreshID else { return }
        background { done in
            Task {
                await self.entered(r)
                done()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        if region.identifier == refreshID {
            manager.requestLocation()   // re-pick the nearest places
        } else {
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["timed-" + region.identifier])
        }
    }

    // MARK: Work

    /// Watch the 19 nearest place spots, plus one circle around the phone that triggers a re-pick when left.
    @MainActor private func rewatch(around loc: CLLocation) async {
        let c = loc.coordinate
        let loaded = await loadTiles(lat: c.latitude, lon: c.longitude)
        let near = FloodPlaces.nearest(19, of: FloodPlaces.watchSpots(in: loaded), to: c.latitude, c.longitude)
        for r in manager.monitoredRegions { manager.stopMonitoring(for: r) }
        for s in near {
            let id = String(format: "flood-%.4f,%.4f", s.lat, s.lon)
            let region = CLCircularRegion(center: CLLocationCoordinate2D(latitude: s.lat, longitude: s.lon), radius: placeRadius, identifier: id)
            region.notifyOnEntry = true
            region.notifyOnExit = true
            manager.startMonitoring(for: region)
        }
        // The re-pick circle reaches about halfway to the farthest watched spot (at least 2km, at most 20km).
        let reach = min(20_000, max(2_000, (near.last?.metres ?? 20_000) / 2))
        let refresh = CLCircularRegion(center: c, radius: min(reach, manager.maximumRegionMonitoringDistance), identifier: refreshID)
        refresh.notifyOnEntry = false
        refresh.notifyOnExit = true
        manager.startMonitoring(for: refresh)
    }

    /// With the app open (or after a location fix): already in a place while the tide rises -> warn.
    @MainActor private func checkNow(at loc: CLLocation) async {
        let c = loc.coordinate
        let loaded = await loadTiles(lat: c.latitude, lon: c.longitude)
        guard FloodPlaces.contains(lat: c.latitude, lon: c.longitude, accuracy: loc.horizontalAccuracy, in: loaded) else { return }
        let id = String(format: "here-%.2f,%.2f", c.latitude, c.longitude)
        if await tide.rising(lat: c.latitude, lon: c.longitude) == true { warn(id: id, lat: c.latitude, lon: c.longitude) }
    }

    @MainActor private func entered(_ r: CLCircularRegion) async {
        let c = r.center
        switch await tide.rising(lat: c.latitude, lon: c.longitude) {
        case true?:
            warn(id: r.identifier, lat: c.latitude, lon: c.longitude)
        case false?:
            // Falling: time the alert for low water, when the flood tide starts (cancelled if the phone leaves first).
            if let low = await tide.nextLowWater(lat: c.latitude, lon: c.longitude), low > Date() {
                schedule(id: "timed-" + r.identifier, at: low)
            }
        case nil:
            break   // no signal: nothing reliable to say
        }
    }

    @MainActor private func warn(id: String, lat: Double, lon: Double) {
        let now = Date(), k = 111_320 * cos(lat * .pi / 180)
        lastWarned.removeAll { now.timeIntervalSince($0.at) >= FloodWarning.quiet }
        if lastWarned.contains(where: { hypot(($0.lon - lon) * k, ($0.lat - lat) * 111_320) < FloodWarning.quietMetres }) { return }
        lastWarned.append((lat, lon, now))
        DispatchQueue.main.async {
            if UIApplication.shared.applicationState == .active { self.onWarning?() } else { self.schedule(id: id, at: nil) }
        }
    }

    private func schedule(id: String, at date: Date?) {
        let content = UNMutableNotificationContent()
        content.title = "\(FloodWarning.title) \(FloodWarning.subtitle)"
        content.body = FloodWarning.text
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.userInfo = ["flood": true]
        let trigger = date.map { UNTimeIntervalNotificationTrigger(timeInterval: max(1, $0.timeIntervalSinceNow), repeats: false) }
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    private func pendingIDs() -> [String] { manager.monitoredRegions.map { "timed-" + $0.identifier } }

    /// Place tiles within about 30km, fetched from the web app's flood/ folder and kept on disk.
    @MainActor private func loadTiles(lat: Double, lon: Double) async -> [FloodTile] {
        var keys = Set<String>()
        for a in stride(from: -0.3, through: 0.3, by: 0.3) { for o in stride(from: -0.45, through: 0.45, by: 0.45) { keys.insert(FloodTile.key(lat: lat + a, lon: lon + o)) } }
        var out: [FloodTile] = []
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("flood", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for k in keys {
            if let t = tiles[k] { out.append(t); continue }
            let file = folder.appendingPathComponent(k + ".json")
            var data = try? Data(contentsOf: file)
            if data == nil, let (d, resp) = try? await URLSession.shared.data(from: Self.tilesURL.appendingPathComponent(k + ".json")) {
                let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
                if status == 200 { data = d; try? d.write(to: file) } else if status == 404 { data = Data("[]".utf8); try? data?.write(to: file) }
            }
            if let data, let t = try? FloodTile(json: data) { tiles[k] = t; out.append(t) }
        }
        return out
    }

    /// Ask iOS for a little time to finish when woken in the background.
    private func background(_ work: (@escaping () -> Void) -> Void) {
        var task: UIBackgroundTaskIdentifier = .invalid
        task = UIApplication.shared.beginBackgroundTask(withName: "flood") { UIApplication.shared.endBackgroundTask(task) }
        work { DispatchQueue.main.async { UIApplication.shared.endBackgroundTask(task) } }
    }
}

/// Shows the warning when a Rising Tide notification is tapped, and lets one show while the app is open.
final class FloodNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = FloodNotificationDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if response.notification.request.content.userInfo["flood"] != nil { DispatchQueue.main.async { FloodMonitor.shared.onWarning?() } }
        completionHandler()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if notification.request.content.userInfo["flood"] != nil { DispatchQueue.main.async { FloodMonitor.shared.onWarning?() }; completionHandler([]) }
        else { completionHandler([.banner, .sound]) }
    }
}
