import Foundation
import CoreLocation
import UserNotifications
import UIKit
import os
import ForecastKit

private let log = Logger(subsystem: "com.tidalcompass.beachforecast", category: "flood")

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
    var onWarning: ((String) -> Void)? { didSet { if let t = pendingWarning, let onWarning { pendingWarning = nil; onWarning(t) } } }
    /// A tapped notification's words, kept until the screen is ready: when iOS started the app in the background to check the
    /// tide, the 3D Forecast screen hasn't appeared yet, so nothing was there to show the red warning (iPhone test, 29 Dec 2026).
    var pendingWarning: String?

    /// Shows the red warning now if the screen is ready, or as soon as it is.
    func showWarning(_ text: String) {
        if let onWarning { onWarning(text) } else { pendingWarning = text }
    }
    /// Called on the main thread when location or notification permission changes, so the switch's note can update.
    var onPermissionChange: (() -> Void)?

    private let manager = CLLocationManager()
    private let tide = FloodTideClient()
    private var tiles: [String: FloodTile] = [:]   // only touched on the main actor (a crash on 27 Dec came from two location updates at once)
    /// The high water of the last rising tide warned about (kept on the phone, so a restart doesn't warn twice): one alert
    /// per rising tide (William, 28 Dec 2026).
    private static let warnedKey = "floodWarnedHW"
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
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            log.info("notifications granted: \(granted, privacy: .public)")
            DispatchQueue.main.async { self.onPermissionChange?() }
        }
        log.info("alerts on, location status \(self.manager.authorizationStatus.rawValue, privacy: .public)")
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() } else { startWatching() }
    }

    func turnOff() {
        UserDefaults.standard.set(false, forKey: Self.enabledKey)
        // Cancel the timed alerts while the watched areas (which name them) are still known, then stop watching.
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: pendingIDs())
        manager.stopMonitoringSignificantLocationChanges()
        manager.stopUpdatingLocation()
        for r in manager.monitoredRegions { manager.stopMonitoring(for: r) }
        log.info("alerts off")
    }

    /// Why alerts can't fully work right now, in words for the person, or nil when they can (simulator test 27 Dec:
    /// with location set to Never the switch turned on and said nothing, so someone could think they were covered).
    func problem() async -> String? {
        let n = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        switch manager.authorizationStatus {
        case .denied, .restricted:
            return "Alerts can't work: location for this app is set to Never. Set it to Always in Settings."
        case .authorizedWhenInUse:
            return "Alerts only work while the app is open: location is set to While Using. Set it to Always in Settings."
        default:
            break
        }
        if n == .denied { return "Alerts can't reach you: notifications for this app are off. Turn them on in Settings." }
        return nil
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
            log.info("not watching: location status \(self.manager.authorizationStatus.rawValue, privacy: .public)")
        }
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        log.info("location status now \(manager.authorizationStatus.rawValue, privacy: .public)")
        if enabled { startWatching() }
        DispatchQueue.main.async { self.onPermissionChange?() }
    }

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

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) { log.error("location failed: \(error.localizedDescription, privacy: .public)") }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard enabled, let r = region as? CLCircularRegion, r.identifier != refreshID else { return }
        log.info("entered \(r.identifier)")
        background { done in
            Task {
                await self.entered(r)
                done()
            }
        }
    }

    /// The answer to requestState (and to each crossing): inside a place circle counts as arriving there. One rising tide
    /// warns once within 1km (lastWarned), and a timed alert keeps its id, so a crossing reported twice warns once.
    func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        guard enabled, state == .inside, let r = region as? CLCircularRegion, r.identifier != refreshID else { return }
        log.info("already inside \(r.identifier)")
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
            // iOS reports only crossing INTO a circle: someone already inside when it starts being watched (in the car
            // park, say) would never get one. So ask once, and treat "inside" like arriving (simulator test 28 Dec).
            manager.requestState(for: region)
        }
        // The re-pick circle reaches about halfway to the farthest watched spot (at least 2km, at most 20km).
        let reach = min(20_000, max(2_000, (near.last?.metres ?? 20_000) / 2))
        let refresh = CLCircularRegion(center: c, radius: min(reach, manager.maximumRegionMonitoringDistance), identifier: refreshID)
        refresh.notifyOnEntry = false
        refresh.notifyOnExit = true
        manager.startMonitoring(for: refresh)
        log.info("watching \(near.count, privacy: .public) places from \(loaded.count, privacy: .public) tiles, re-pick circle \(Int(reach), privacy: .public)m")
    }

    /// With the app open (or after a location fix): already in a place while the tide rises -> warn.
    @MainActor private func checkNow(at loc: CLLocation) async {
        let c = loc.coordinate
        let loaded = await loadTiles(lat: c.latitude, lon: c.longitude)
        guard FloodPlaces.contains(lat: c.latitude, lon: c.longitude, accuracy: loc.horizontalAccuracy, in: loaded) else {
            log.info("not in a flood place (\(loaded.count, privacy: .public) tiles loaded)")
            return
        }
        let id = String(format: "here-%.2f,%.2f", c.latitude, c.longitude)
        let rising = await tide.rising(lat: c.latitude, lon: c.longitude)
        log.info("in a flood place, rising: \(String(describing: rising), privacy: .public)")
        if rising == true { await warn(id: id, lat: c.latitude, lon: c.longitude) }
    }

    @MainActor private func entered(_ r: CLCircularRegion) async {
        let c = r.center
        let rising = await tide.rising(lat: c.latitude, lon: c.longitude)
        log.info("\(r.identifier) rising: \(String(describing: rising), privacy: .public)")
        switch rising {
        case true?:
            await warn(id: r.identifier, lat: c.latitude, lon: c.longitude)
        case false?:
            // Falling: time the alert for low water, when the flood tide starts (cancelled if the phone leaves first).
            // Only one timed alert waits at a time, so a walk past three bays doesn't bring three at low water.
            if let low = await tide.nextLowWater(lat: c.latitude, lon: c.longitude), low > Date() {
                let high = await tide.nextHighWater(lat: c.latitude, lon: c.longitude, now: low.addingTimeInterval(1800))
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: pendingIDs())
                schedule(id: "timed-" + r.identifier, at: low, highWater: high)
            }
        case nil:
            break   // no signal: nothing reliable to say
        }
    }

    /// Once per rising tide: not if this tide's high water was already warned about here, or by a timed alert already shown.
    @MainActor private func warn(id: String, lat: Double, lon: Double) async {
        let high = await tide.nextHighWater(lat: lat, lon: lon)
        if await Self.alreadyWarned(high) { log.info("already warned for this tide"); return }
        // Checked again with no wait before saving: two circles reported at once can both get past the check above.
        if Self.savedSameTide(high) { return }
        Self.markWarned(high)
        if UIApplication.shared.applicationState == .active { onWarning?(FloodWarning.text(at: nil, highWater: high.map(Self.clock))) }
        else { schedule(id: id, at: nil, highWater: high) }
    }

    /// Also used for a place picked in the app, so the tide that warned where the phone is doesn't warn again there.
    static func alreadyWarned(_ high: Date?) async -> Bool {
        if savedSameTide(high) { return true }
        let h = (high ?? Date().addingTimeInterval(6 * 3600)).timeIntervalSince1970
        let shown = await UNUserNotificationCenter.current().deliveredNotifications()
        return shown.contains { n in (n.request.content.userInfo["hw"] as? Double).map { abs($0 - h) < FloodWarning.sameTide } ?? false }
    }

    static func savedSameTide(_ high: Date?) -> Bool {
        let h = (high ?? Date().addingTimeInterval(6 * 3600)).timeIntervalSince1970, saved = UserDefaults.standard.double(forKey: warnedKey)
        return saved > 0 && abs(saved - h) < FloodWarning.sameTide
    }

    static func markWarned(_ high: Date?) {
        UserDefaults.standard.set((high ?? Date().addingTimeInterval(6 * 3600)).timeIntervalSince1970, forKey: warnedKey)
    }

    static func clock(_ d: Date) -> String {
        // Flood places are all in Britain (and Ireland, same clock): UK time, never the phone's own zone. On the Kent coast a
        // phone can pick up a French mast and switch to French time (William, 29 Dec 2026).
        Units.clock(d, in: TimeZone(identifier: "Europe/London")!)
    }

    private func schedule(id: String, at date: Date?, highWater: Date?) {
        let content = UNMutableNotificationContent()
        content.title = FloodWarning.heading
        content.body = FloodWarning.text(at: nil, highWater: highWater.map(Self.clock))
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.userInfo = ["flood": true, "hw": (highWater ?? (date ?? Date()).addingTimeInterval(6 * 3600)).timeIntervalSince1970]
        let trigger = date.map { UNTimeIntervalNotificationTrigger(timeInterval: max(1, $0.timeIntervalSinceNow), repeats: false) }
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { error in
            if let error { log.error("notification \(id) failed: \(error.localizedDescription, privacy: .public)") } else { log.info("notification \(id) scheduled, at \(String(describing: date), privacy: .public)") }
        }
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
        let c = response.notification.request.content
        if c.userInfo["flood"] != nil {
            if let hw = c.userInfo["hw"] as? Double { UserDefaults.standard.set(hw, forKey: "floodWarnedHW") }
            DispatchQueue.main.async { FloodMonitor.shared.showWarning(c.body) }
        }
        completionHandler()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let c = notification.request.content
        if c.userInfo["flood"] != nil {
            if let hw = c.userInfo["hw"] as? Double { UserDefaults.standard.set(hw, forKey: "floodWarnedHW") }
            DispatchQueue.main.async { FloodMonitor.shared.showWarning(c.body) }
            completionHandler([])
        }
        else { completionHandler([.banner, .sound]) }
    }
}
