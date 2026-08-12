import CoreLocation
import Foundation

struct TravelEstimate: Equatable, Sendable {
    enum Mode: Equatable, Sendable {
        case nearby
        case train
        case flight

        var title: String {
            switch self {
            case .nearby: "À proximité"
            case .train: "Train"
            case .flight: "Avion"
            }
        }

        var symbol: String {
            switch self {
            case .nearby: "location.fill"
            case .train: "train.side.front.car"
            case .flight: "airplane"
            }
        }
    }

    let mode: Mode
    let durationMinutes: Int

    var durationText: String {
        guard mode != .nearby else { return "Vous êtes ici" }
        let hours = durationMinutes / 60
        let minutes = durationMinutes % 60
        if minutes == 0 { return "≈ \(hours) h" }
        return "≈ \(hours) h \(minutes)"
    }
}

enum CityTravelEstimator {
    static func fastest(from origin: Coordinate?, to city: City) -> TravelEstimate? {
        guard let origin else { return nil }

        let originLocation = CLLocation(
            latitude: origin.latitude,
            longitude: origin.longitude
        )
        let destinationLocation = CLLocation(
            latitude: city.coordinate.latitude,
            longitude: city.coordinate.longitude
        )
        let distanceKilometers = originLocation.distance(from: destinationLocation) / 1_000

        if distanceKilometers < 40 {
            return TravelEstimate(mode: .nearby, durationMinutes: 0)
        }

        // Includes an airport allowance so the comparison represents a useful
        // city-to-city estimate rather than flight time alone.
        let flightMinutes = roundedToFive((distanceKilometers / 760 * 60) + 150)
        var candidates = [TravelEstimate(mode: .flight, durationMinutes: max(75, flightMinutes))]

        if isInEuropeanRailArea(origin), europeanRailCities.contains(city.name), distanceKilometers < 1_300 {
            let trainMinutes = roundedToFive((distanceKilometers / 180 * 60) + 45)
            candidates.append(TravelEstimate(mode: .train, durationMinutes: max(45, trainMinutes)))
        }

        return candidates.min { $0.durationMinutes < $1.durationMinutes }
    }

    private static let europeanRailCities: Set<String> = [
        "Paris", "Lisbonne", "London", "Barcelona", "Rome"
    ]

    private static func isInEuropeanRailArea(_ coordinate: Coordinate) -> Bool {
        (35...61).contains(coordinate.latitude) && (-11...30).contains(coordinate.longitude)
    }

    private static func roundedToFive(_ minutes: Double) -> Int {
        Int((minutes / 5).rounded()) * 5
    }
}
