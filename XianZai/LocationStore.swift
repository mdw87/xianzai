//
//  LocationStore.swift
//  XianZai
//
//  Grabs a coarse location once per app launch and shares it with the
//  widget so its scene can use real sunrise/sunset times.
//

import CoreLocation
import WidgetKit

final class LocationStore: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func refresh() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        AppGroup.store(latitude: location.coordinate.latitude,
                       longitude: location.coordinate.longitude)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
