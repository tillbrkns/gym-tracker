import CoreLocation

/// Fragt den Standort nur beim Öffnen der App einmal ab. Er bleibt auf dem iPhone.
@MainActor final class Standortdienst: NSObject, CLLocationManagerDelegate {
    static let shared = Standortdienst()
    private let m = CLLocationManager()
    private var warten: [CheckedContinuation<CLLocation?, Never>] = []
    private var erlaubnis: [CheckedContinuation<Void, Never>] = []

    override init() {
        super.init()
        m.delegate = self
        m.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var verboten: Bool { m.authorizationStatus == .denied || m.authorizationStatus == .restricted }

    func ort() async -> CLLocation? {
        if m.authorizationStatus == .notDetermined {
            await withCheckedContinuation { c in
                erlaubnis.append(c)
                m.requestWhenInUseAuthorization()
            }
        }
        guard m.authorizationStatus == .authorizedWhenInUse || m.authorizationStatus == .authorizedAlways else { return nil }
        return await withCheckedContinuation { c in
            warten.append(c)
            if warten.count == 1 { m.requestLocation() }
        }
    }

    /// Stellt das Gym ein, in dem man gerade ist. Während eines Trainings bleibt alles, wie es ist.
    func gymErkennen() async {
        let s = Speicher.shared
        guard s.daten.einstellungen.gymErkennen, s.daten.laufend == nil, s.daten.gyms.contains(where: { $0.breite != nil }), let hier = await ort() else { return }
        let nah = s.daten.gyms.compactMap { g -> (String, Double)? in
            guard let b = g.breite, let l = g.laenge else { return nil }
            return (g.id, hier.distance(from: CLLocation(latitude: b, longitude: l)))
        }.min { $0.1 < $1.1 }
        if let nah, nah.1 < 300, s.daten.laufend == nil { s.aendern { $0.gymWaehlen(nah.0) } }
    }

    private func fertig(_ l: CLLocation?) { let w = warten; warten = []; w.forEach { $0.resume(returning: l) } }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let l = locations.last
        Task { @MainActor in self.fertig(l) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.fertig(nil) }
    }
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard self.m.authorizationStatus != .notDetermined else { return }
            let e = self.erlaubnis; self.erlaubnis = []; e.forEach { $0.resume() }
        }
    }
}
