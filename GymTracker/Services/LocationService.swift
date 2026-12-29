import CoreLocation

/// Asks for the location once when the app opens. It never leaves the iPhone.
@MainActor final class LocationService: NSObject, CLLocationManagerDelegate {
    static let shared = LocationService()
    private let m = CLLocationManager()
    private var locationWaiters: [CheckedContinuation<CLLocation?, Never>] = []
    private var permissionWaiters: [CheckedContinuation<Void, Never>] = []

    override init() {
        super.init()
        m.delegate = self
        m.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var isDenied: Bool { m.authorizationStatus == .denied || m.authorizationStatus == .restricted }

    func currentLocation() async -> CLLocation? {
        if m.authorizationStatus == .notDetermined {
            await withCheckedContinuation { c in
                permissionWaiters.append(c)
                m.requestWhenInUseAuthorization()
            }
        }
        guard m.authorizationStatus == .authorizedWhenInUse || m.authorizationStatus == .authorizedAlways else { return nil }
        return await withCheckedContinuation { c in
            locationWaiters.append(c)
            if locationWaiters.count == 1 { m.requestLocation() }
        }
    }

    /// Selects the gym you are in. Nothing changes during a workout.
    func detectGym() async {
        let s = AppStore.shared
        guard s.data.settings.detectGym, s.data.activeWorkout == nil, s.data.gyms.contains(where: { $0.latitude != nil }), let here = await currentLocation() else { return }
        let nearest = s.data.gyms.compactMap { g -> (String, Double)? in
            guard let b = g.latitude, let l = g.longitude else { return nil }
            return (g.id, here.distance(from: CLLocation(latitude: b, longitude: l)))
        }.min { $0.1 < $1.1 }
        if let nearest, nearest.1 < 300, s.data.activeWorkout == nil { s.update { $0.selectGym(nearest.0) } }
    }

    private func deliver(_ l: CLLocation?) { let w = locationWaiters; locationWaiters = []; w.forEach { $0.resume(returning: l) } }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let l = locations.last
        Task { @MainActor in self.deliver(l) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.deliver(nil) }
    }
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard self.m.authorizationStatus != .notDetermined else { return }
            let e = self.permissionWaiters; self.permissionWaiters = []; e.forEach { $0.resume() }
        }
    }
}
