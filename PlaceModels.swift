import Foundation

struct Place: Identifiable, Codable, Hashable, Sendable {
    enum Category: String, Codable, Sendable {
        case landmark, food, cafe, garden, museum, market, nightlife, shop

        var title: String {
            switch self {
            case .landmark: "Incontournable"
            case .food: "Cuisine"
            case .cafe: "Café"
            case .garden: "Jardin"
            case .museum: "Musée"
            case .market: "Marché"
            case .nightlife: "Sortie"
            case .shop: "Boutique"
            }
        }
    }

    let id: UUID
    let cityID: UUID
    let name: String
    let category: Category
    let summary: String
    let address: String
    let neighborhood: String
    let hours: String
    let coordinate: Coordinate
    let artwork: ArtworkStyle
    let metadata: ContentMetadata
}

struct RouteStop: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let placeID: UUID?
    let name: String
    let note: String
    let coordinate: Coordinate
}

struct WalkingRoute: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let cityID: UUID
    let title: String
    let subtitle: String
    let durationMinutes: Int
    let distanceKilometers: Double
    let stops: [RouteStop]
    let metadata: ContentMetadata
}

struct EssentialInfo: Identifiable, Codable, Hashable, Sendable {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case transport, emergency, money, health, connectivity, usefulAddress

        var title: String {
            switch self {
            case .transport: "Transport"
            case .emergency: "Urgences"
            case .money: "Argent"
            case .health: "Santé"
            case .connectivity: "Connexion"
            case .usefulAddress: "Adresses utiles"
            }
        }
    }

    let id: UUID
    let cityID: UUID
    let kind: Kind
    let title: String
    let detail: String
    let symbol: String
    let coordinate: Coordinate?
    let metadata: ContentMetadata
}
