import CoreLocation
import ForecastKit

/// Opens on the beach nearest the phone (William, 24 Dec 2026; web NEAR, v=226): once each time the app is opened, one location
/// fix, the nearest beach in App/Beaches.json. Worked out on the phone; the position is never sent anywhere. It uses the same
/// location permission as Rising Tide; without a position the app keeps the last beach picked (Deal the first time).
@MainActor
final class NearestBeach: NSObject, CLLocationManagerDelegate {
    static let shared = NearestBeach()
    static let all: [BeachListing] = Bundle.main.url(forResource: "Beaches", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? Beaches.decode($0) } ?? []
    /// Only beaches in countries that are switched on (Countries).
    static var list: [BeachListing] { let u = Countries.unlocked; return all.filter { Countries.isOn(label: $0.label) || u.contains($0.key) } }
    private let manager = CLLocationManager()
    private var done: ((String) -> Void)?

    /// Ask for the permission (once, after the first-open notice). People who refuse keep the last beach.
    func askPermission(then completion: @escaping (String) -> Void) {
        manager.delegate = self
        guard manager.authorizationStatus == .notDetermined else { return }
        afterGrant = completion
        manager.requestWhenInUseAuthorization()
    }
    private var afterGrant: ((String) -> Void)?

    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        Task { @MainActor in if let c = afterGrant { afterGrant = nil; pick(c) } }   // just allowed: open on the nearest now
    }

    /// One fix, then the nearest beach's key, only if location is already allowed.
    func pick(_ completion: @escaping (String) -> Void) {
        manager.delegate = self
        let s = manager.authorizationStatus
        guard s == .authorizedWhenInUse || s == .authorizedAlways else { return }
        done = completion
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.requestLocation()
    }

    /// One fix for Coach Finder's "Sort by distance from me" (asks for When In Use if it hasn't been asked yet).
    /// Like the web app, the position stays on the phone.
    func position(_ completion: @escaping (CLLocationCoordinate2D) -> Void) {
        manager.delegate = self
        coord = completion
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
        manager.requestLocation()
    }
    private var coord: ((CLLocationCoordinate2D) -> Void)?

    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in
            if let f = coord { coord = nil; f(c) }
            if let d = done, let b = Beaches.nearest(to: c.latitude, c.longitude, in: Self.list) { d(b.key) }
            done = nil
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in done = nil; coord = nil }   // keep the last beach
    }
}
