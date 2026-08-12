import Foundation
import MapKit

struct MockCityRepository: CityRepository {
    func cities() async throws -> [City] { MockData.cities }
    func city(id: UUID) async throws -> City? { MockData.cities.first { $0.id == id } }
    func searchCities(query: String) async throws -> [City] {
        guard !query.isEmpty else { return MockData.cities }
        return MockData.cities.filter {
            $0.name.localizedCaseInsensitiveContains(query) || $0.country.localizedCaseInsensitiveContains(query)
        }
    }
}

struct MockPlacesRepository: PlacesRepository {
    func places(in cityID: UUID) async throws -> [Place] { MockData.places.filter { $0.cityID == cityID } }
    func place(id: UUID) async throws -> Place? { MockData.places.first { $0.id == id } }
}

struct MockGuideRepository: GuideRepository {
    func guide(for cityID: UUID) async throws -> CityGuide? { MockData.guides.first { $0.cityID == cityID } }
    func routes(for cityID: UUID) async throws -> [WalkingRoute] { MockData.routes.filter { $0.cityID == cityID } }
    func route(id: UUID) async throws -> WalkingRoute? { MockData.routes.first { $0.id == id } }
    func essentials(for cityID: UUID) async throws -> [EssentialInfo] { MockData.essentials.filter { $0.cityID == cityID } }
}

struct MockRecommendationService: RecommendationService {
    func recommendations(for cityID: UUID, context: RecommendationContext) async throws -> [Place] {
        Array(MockData.places.filter { $0.cityID == cityID }.prefix(4))
    }
}

struct MockAIService: AIServiceProtocol {
    func personalizeGuide(_ guide: CityGuide, context: RecommendationContext) async throws -> CityGuide { guide }

    func generateRoute(city: City, places: [Place], context: RecommendationContext) async throws -> WalkingRoute {
        let stops = places.prefix(4).map {
            RouteStop(id: UUID(), placeID: $0.id, name: $0.name, note: $0.summary, coordinate: $0.coordinate)
        }
        return WalkingRoute(id: UUID(), cityID: city.id, title: "Un parcours pour vous", subtitle: "Une sélection simple selon vos envies", durationMinutes: 120, distanceKilometers: 2.8, stops: stops, metadata: .editorial)
    }

    func answerContextualQuestion(_ question: String, city: City) async throws -> String { "Cette fonctionnalité sera disponible prochainement." }
    func summarizeLocalInformation(_ items: [String], city: City) async throws -> String { items.joined(separator: " · ") }
    func rankRecommendations(_ places: [Place], context: RecommendationContext) async throws -> [Place] { places }
}

struct MockLocationService: LocationService {
    func currentLocation() async throws -> Coordinate? { nil }
}

struct AppleMapService: MapService {
    func mapItem(for place: Place) -> MKMapItem {
        let item = MKMapItem(location: CLLocation(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude), address: nil)
        item.name = place.name
        return item
    }
}

struct UserDefaultsSavedRepository: SavedRepository {
    private let key = "saved-items-v1"

    func load() -> [SavedItem] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([SavedItem].self, from: data)) ?? []
    }

    func save(_ items: [SavedItem]) {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
