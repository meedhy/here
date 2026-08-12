import Foundation
import MapKit

protocol CityRepositoryProtocol: Sendable {
    func cities() async throws -> [City]
    func city(id: UUID) async throws -> City?
    func searchCities(query: String) async throws -> [City]
}

typealias CityRepository = CityRepositoryProtocol

protocol PlacesRepository: Sendable {
    func places(in cityID: UUID) async throws -> [Place]
    func place(id: UUID) async throws -> Place?
}

protocol GuideRepository: Sendable {
    func guide(for cityID: UUID) async throws -> CityGuide?
    func routes(for cityID: UUID) async throws -> [WalkingRoute]
    func route(id: UUID) async throws -> WalkingRoute?
    func essentials(for cityID: UUID) async throws -> [EssentialInfo]
}

protocol RecommendationService: Sendable {
    func recommendations(for cityID: UUID, context: RecommendationContext) async throws -> [Place]
}

protocol AIServiceProtocol: Sendable {
    func personalizeGuide(_ guide: CityGuide, context: RecommendationContext) async throws -> CityGuide
    func generateRoute(city: City, places: [Place], context: RecommendationContext) async throws -> WalkingRoute
    func answerContextualQuestion(_ question: String, city: City) async throws -> String
    func summarizeLocalInformation(_ items: [String], city: City) async throws -> String
    func rankRecommendations(_ places: [Place], context: RecommendationContext) async throws -> [Place]
}

protocol LocationService: Sendable {
    func currentLocation() async throws -> Coordinate?
}

protocol MapService: Sendable {
    func mapItem(for place: Place) -> MKMapItem
}

protocol SavedRepository: Sendable {
    func load() -> [SavedItem]
    func save(_ items: [SavedItem])
}

protocol CityStoryProvider: Sendable {
    func storyCards(for city: City, context: RecommendationContext) async throws -> [CityStoryCard]
}
