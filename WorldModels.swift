import Foundation
import SwiftData

struct CityState: OptionSet, Hashable, Sendable {
    let rawValue: Int

    static let available = CityState(rawValue: 1 << 0)
    static let visited = CityState(rawValue: 1 << 1)
    static let saved = CityState(rawValue: 1 << 2)
    static let selected = CityState(rawValue: 1 << 3)
    static let located = CityState(rawValue: 1 << 4)
}

struct LocatedPlace: Identifiable, Equatable, Sendable {
    let coordinate: Coordinate
    let cityName: String?
    let countryName: String?

    var id: Coordinate { coordinate }

    var displayName: String {
        cityName ?? "Votre position"
    }
}

@Model
final class VisitedCity {
    @Attribute(.unique) var cityID: UUID
    var visitedAt: Date
    var visitCount: Int
    var note: String?
    var favorite: Bool?

    init(
        cityID: UUID,
        visitedAt: Date = .now,
        visitCount: Int = 1,
        note: String? = nil,
        favorite: Bool? = nil
    ) {
        self.cityID = cityID
        self.visitedAt = visitedAt
        self.visitCount = visitCount
        self.note = note
        self.favorite = favorite
    }
}
