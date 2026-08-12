import Foundation
import CoreLocation

struct Coordinate: Codable, Hashable, Sendable {
    let latitude: Double
    let longitude: Double
    var clLocationCoordinate2D: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}

struct City: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let slug: String
    let name: String
    let country: String
    let tagline: String
    let overview: String
    let artwork: ArtworkStyle
    let coordinate: Coordinate
    let weatherPlaceholder: String
    var timeZoneIdentifier: String? = nil
    var continentIdentifier: String? = nil
    let metadata: ContentMetadata
    var heroImageURL: URL? = nil
    var heroImageCredit: ImageCredit? = nil
}

extension City {
    var continent: WorldContinent {
        if let continentIdentifier,
           let continent = WorldContinent(rawValue: continentIdentifier) {
            return continent
        }
        let region = timeZone.identifier.split(separator: "/").first.map(String.init)
        return switch region {
        case "Africa": .africa
        case "America": .americas
        case "Asia": .asia
        case "Australia", "Pacific": .oceania
        default: .europe
        }
    }

    var timeZone: TimeZone {
        if let timeZoneIdentifier, let timeZone = TimeZone(identifier: timeZoneIdentifier) {
            return timeZone
        }

        let fallbackIdentifiers = [
            "Marrakech": "Africa/Casablanca",
            "Paris": "Europe/Paris",
            "Kinshasa": "Africa/Kinshasa",
            "Lisbonne": "Europe/Lisbon",
            "Tokyo": "Asia/Tokyo",
            "Dakar": "Africa/Dakar",
            "London": "Europe/London",
            "New York": "America/New_York",
            "Barcelona": "Europe/Madrid",
            "Rome": "Europe/Rome"
        ]

        return fallbackIdentifiers[name].flatMap(TimeZone.init(identifier:)) ?? .current
    }
}

enum WorldContinent: String, CaseIterable, Identifiable, Sendable {
    case africa
    case americas
    case asia
    case europe
    case oceania

    var id: Self { self }

    var title: String {
        switch self {
        case .africa: "Afrique"
        case .americas: "Amériques"
        case .asia: "Asie"
        case .europe: "Europe"
        case .oceania: "Océanie"
        }
    }

    var symbol: String {
        switch self {
        case .africa, .europe: "globe.europe.africa"
        case .americas: "globe.americas"
        case .asia, .oceania: "globe.asia.australia"
        }
    }
}

enum ArtworkStyle: String, Codable, Hashable, Sendable {
    case terracotta, blue, emerald, violet, coral, gold
}

struct CityCategory: Identifiable, Codable, Hashable, Sendable {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case discover, eat, nightlife, walk, culture, shopping, kids, essentials

        var title: String {
            switch self {
            case .discover: "Découvrir"
            case .eat: "Manger"
            case .nightlife: "Sortir"
            case .walk: "Marcher"
            case .culture: "Culture"
            case .shopping: "Shopping"
            case .kids: "Avec des enfants"
            case .essentials: "Essentiels"
            }
        }

        var symbol: String {
            switch self {
            case .discover: "sparkles"
            case .eat: "fork.knife"
            case .nightlife: "moon.stars"
            case .walk: "figure.walk"
            case .culture: "building.columns"
            case .shopping: "bag"
            case .kids: "figure.2.and.child.holdinghands"
            case .essentials: "cross.case"
            }
        }
    }

    let id: UUID
    let kind: Kind
    let intro: String
    let bestAreas: [String]
    let goodToKnow: [String]
    let caution: String?
    let featuredRouteID: UUID?
    let placeIDs: [UUID]
    let metadata: ContentMetadata
}

struct Neighborhood: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let summary: String
    let symbol: String
}

struct LocalTip: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let text: String
    let symbol: String
    let metadata: ContentMetadata
}

struct CityGuide: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let cityID: UUID
    let categories: [CityCategory]
    let neighborhoods: [Neighborhood]
    let tips: [LocalTip]
    let todayHighlights: [UUID]
    let routeIDs: [UUID]
}
