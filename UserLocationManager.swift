@preconcurrency import CoreLocation
import MapKit
import Observation

@MainActor
@Observable
final class UserLocationManager: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    private(set) var authorizationStatus: CLAuthorizationStatus
    private(set) var coordinate: Coordinate?
    private(set) var locatedPlace: LocatedPlace?
    private(set) var isLocating = false
    private var reverseGeocodingRequest: MKReverseGeocodingRequest?

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    func requestLocation() {
        switch authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            isLocating = true
            manager.requestLocation()
        case .denied, .restricted:
            break
        @unknown default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if isAuthorized { requestLocation() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        let coordinate = Coordinate(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude
        )
        locatedPlace = nil
        self.coordinate = coordinate
        isLocating = false
        resolvePlace(for: location, coordinate: coordinate)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        isLocating = false
    }

    private func resolvePlace(for location: CLLocation, coordinate: Coordinate) {
        reverseGeocodingRequest?.cancel()
        guard let request = MKReverseGeocodingRequest(location: location) else {
            locatedPlace = LocatedPlace(coordinate: coordinate, cityName: nil, countryName: nil)
            return
        }

        request.preferredLocale = Locale(identifier: "fr_FR")
        reverseGeocodingRequest = request

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let mapItem = try await request.mapItems.first
                guard !request.isCancelled else { return }
                locatedPlace = LocatedPlace(
                    coordinate: coordinate,
                    cityName: mapItem?.addressRepresentations?.cityName,
                    countryName: mapItem?.addressRepresentations?.regionName
                )
            } catch {
                guard !request.isCancelled else { return }
                locatedPlace = LocatedPlace(coordinate: coordinate, cityName: nil, countryName: nil)
            }
            reverseGeocodingRequest = nil
        }
    }

    static var preview: UserLocationManager { UserLocationManager() }
}
