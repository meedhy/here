import Foundation
import Observation

enum AppLoadStatus: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case partial(failedSections: Int)
    case failed(message: String)
}

@MainActor
@Observable
final class AppState {
    private let cityRepository: any CityRepository
    private let placesRepository: any PlacesRepository
    private let guideRepository: any GuideRepository
    private let savedRepository: any SavedRepository
    private let cityStoryProvider: any CityStoryProvider

    var cities: [City] = []
    var places: [Place] = []
    var guides: [CityGuide] = []
    var routes: [WalkingRoute] = []
    var essentials: [EssentialInfo] = []
    var savedItems: [SavedItem] = []
    var cityStories: [CityStoryCard] = []
    private(set) var loadStatus: AppLoadStatus = .idle
    private var loadingCityIDs: Set<UUID> = []
    private var loadedCityIDs: Set<UUID> = []
    private var failedSectionsByCityID: [UUID: Int] = [:]

    var isLoading: Bool { loadStatus == .loading }

    init(
        cityRepository: any CityRepository = MockCityRepository(),
        placesRepository: any PlacesRepository = MockPlacesRepository(),
        guideRepository: any GuideRepository = MockGuideRepository(),
        savedRepository: any SavedRepository = UserDefaultsSavedRepository(),
        cityStoryProvider: any CityStoryProvider = MockCityStoryProvider()
    ) {
        self.cityRepository = cityRepository
        self.placesRepository = placesRepository
        self.guideRepository = guideRepository
        self.savedRepository = savedRepository
        self.cityStoryProvider = cityStoryProvider
        savedItems = savedRepository.load()
    }

    func load(force: Bool = false) async {
        guard loadStatus != .loading else { return }
        guard force || cities.isEmpty else { return }
        loadStatus = .loading

        do {
            let loadedCities = try await cityRepository.cities()
            guard !loadedCities.isEmpty else {
                loadStatus = .failed(message: "Aucune ville n’est disponible pour le moment.")
                return
            }

            let availableCityIDs = Set(loadedCities.map(\.id))
            cities = loadedCities
            places.removeAll { !availableCityIDs.contains($0.cityID) }
            guides.removeAll { !availableCityIDs.contains($0.cityID) }
            routes.removeAll { !availableCityIDs.contains($0.cityID) }
            essentials.removeAll { !availableCityIDs.contains($0.cityID) }
            cityStories.removeAll { !availableCityIDs.contains($0.cityID) }
            loadedCityIDs.formIntersection(availableCityIDs)
            loadingCityIDs.formIntersection(availableCityIDs)
            failedSectionsByCityID = failedSectionsByCityID.filter { availableCityIDs.contains($0.key) }
            updateLoadStatus()
        } catch {
            loadStatus = .failed(
                message: cities.isEmpty
                    ? "Impossible de charger les villes. Vérifiez votre connexion puis réessayez."
                    : "La mise à jour a échoué. Le contenu déjà chargé reste disponible."
            )
        }
    }

    func loadContent(for city: City, force: Bool = false) async {
        guard force || !loadedCityIDs.contains(city.id) else { return }
        guard !loadingCityIDs.contains(city.id) else { return }
        loadingCityIDs.insert(city.id)
        defer { loadingCityIDs.remove(city.id) }

        let placesRepository = self.placesRepository
        let guideRepository = self.guideRepository
        let cityStoryProvider = self.cityStoryProvider
        async let loadedPlaces = captureSection { try await placesRepository.places(in: city.id) }
        async let loadedGuide = captureSection { try await guideRepository.guide(for: city.id) }
        async let loadedRoutes = captureSection { try await guideRepository.routes(for: city.id) }
        async let loadedEssentials = captureSection { try await guideRepository.essentials(for: city.id) }
        async let loadedStories = captureSection {
            try await cityStoryProvider.storyCards(for: city, context: .init())
        }
        let results = await (loadedPlaces, loadedGuide, loadedRoutes, loadedEssentials, loadedStories)
        let bundle = LoadedCityData(
            city: city,
            places: results.0,
            guide: results.1,
            routes: results.2,
            essentials: results.3,
            stories: results.4
        )
        merge(bundle)
        if bundle.failedSectionCount > 0 {
            loadedCityIDs.remove(city.id)
            failedSectionsByCityID[city.id] = bundle.failedSectionCount
        } else {
            loadedCityIDs.insert(city.id)
            failedSectionsByCityID[city.id] = nil
        }
        updateLoadStatus()
    }

    private func merge(_ bundle: LoadedCityData) {
        switch bundle.places {
        case .success(let loadedPlaces):
            places.removeAll { $0.cityID == bundle.city.id }
            places.append(contentsOf: loadedPlaces)
        case .failure:
            break
        }

        switch bundle.guide {
        case .success(let loadedGuide):
            guides.removeAll { $0.cityID == bundle.city.id }
            if let loadedGuide { guides.append(loadedGuide) }
        case .failure:
            break
        }

        switch bundle.routes {
        case .success(let loadedRoutes):
            routes.removeAll { $0.cityID == bundle.city.id }
            routes.append(contentsOf: loadedRoutes)
        case .failure:
            break
        }

        switch bundle.essentials {
        case .success(let loadedEssentials):
            essentials.removeAll { $0.cityID == bundle.city.id }
            essentials.append(contentsOf: loadedEssentials)
        case .failure:
            break
        }

        switch bundle.stories {
        case .success(let loadedStories):
            cityStories.removeAll { $0.cityID == bundle.city.id }
            cityStories.append(contentsOf: loadedStories)
        case .failure:
            break
        }
    }

    func guide(for city: City) -> CityGuide? { guides.first { $0.cityID == city.id } }
    func places(in city: City) -> [Place] { places.filter { $0.cityID == city.id } }
    func routes(in city: City) -> [WalkingRoute] { routes.filter { $0.cityID == city.id } }
    func essentials(in city: City) -> [EssentialInfo] { essentials.filter { $0.cityID == city.id } }
    func stories(in city: City) -> [CityStoryCard] {
        cityStories.filter { $0.cityID == city.id }.sorted { $0.priority > $1.priority }
    }
    func place(id: UUID) -> Place? { places.first { $0.id == id } }
    func route(id: UUID) -> WalkingRoute? { routes.first { $0.id == id } }
    func city(id: UUID) -> City? { cities.first { $0.id == id } }

    func isSaved(_ referenceID: UUID) -> Bool { savedItems.contains { $0.referenceID == referenceID } }

    func toggleSaved(_ referenceID: UUID, kind: SavedItemKind, cityID: UUID? = nil) {
        if let index = savedItems.firstIndex(where: { $0.referenceID == referenceID }) {
            savedItems.remove(at: index)
        } else {
            savedItems.append(
                SavedItem(
                    id: UUID(),
                    kind: kind,
                    referenceID: referenceID,
                    cityID: cityID,
                    savedAt: .now
                )
            )
        }
        savedRepository.save(savedItems)
    }

    func loadSavedContent() async {
        let cityIDs = Set(savedItems.compactMap { item in
            item.kind == .city ? nil : item.cityID
        })
        for cityID in cityIDs {
            guard let city = city(id: cityID) else { continue }
            await loadContent(for: city)
        }
    }

    func retryFailedLoads() async {
        let cityIDs = Set(failedSectionsByCityID.keys)
        await load(force: true)
        for cityID in cityIDs {
            guard let city = city(id: cityID) else { continue }
            await loadContent(for: city, force: true)
        }
    }

    private func updateLoadStatus() {
        let failedSectionCount = failedSectionsByCityID.values.reduce(0, +)
        loadStatus = failedSectionCount == 0
            ? .loaded
            : .partial(failedSections: failedSectionCount)
    }

    static let preview: AppState = {
        let state = AppState()
        state.cities = MockData.cities
        state.places = MockData.places
        state.guides = MockData.guides
        state.routes = MockData.routes
        state.essentials = MockData.essentials
        state.cityStories = MockData.cities.flatMap { MockCityStories.cards(for: $0) }
        return state
    }()

    static func configured(
        bundle: Bundle = .main,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> AppState {
        let configuredValue = environment["CITY_API_BASE_URL"]
            ?? bundle.object(forInfoDictionaryKey: "CITY_API_BASE_URL") as? String
            ?? ProductionCityAPI.baseURL.absoluteString
        guard !configuredValue.isEmpty,
              let baseURL = URL(string: configuredValue) else {
            return AppState()
        }

        let apiKey = environment["CITY_API_KEY"]
            ?? bundle.object(forInfoDictionaryKey: "CITY_API_KEY") as? String
            ?? environment["CITY_API_ANON_KEY"]
            ?? bundle.object(forInfoDictionaryKey: "CITY_API_ANON_KEY") as? String
            ?? ProductionCityAPI.publishableKey
        let remote = RemoteCityRepository(baseURL: baseURL, apiKey: apiKey)
        return AppState(
            cityRepository: remote,
            placesRepository: remote,
            guideRepository: remote,
            savedRepository: UserDefaultsSavedRepository(),
            cityStoryProvider: remote
        )
    }
}

private enum ProductionCityAPI {
    static let baseURL = URL(
        string: "https://snydogmsdbqfkzwxcopm.supabase.co/functions/v1/public-api/"
    )!

    // Supabase publishable keys are intentionally safe to embed in public clients.
    static let publishableKey = "sb_publishable_q5wy89QdLM_uqRyZm1J0rg_tb4H1QIN"
}

private struct LoadedCityData: Sendable {
    let city: City
    let places: SectionResult<[Place]>
    let guide: SectionResult<CityGuide?>
    let routes: SectionResult<[WalkingRoute]>
    let essentials: SectionResult<[EssentialInfo]>
    let stories: SectionResult<[CityStoryCard]>

    var failedSectionCount: Int {
        [places.didFail, guide.didFail, routes.didFail, essentials.didFail, stories.didFail]
            .filter { $0 }
            .count
    }
}

private enum SectionResult<Value: Sendable>: Sendable {
    case success(Value)
    case failure

    var didFail: Bool {
        if case .failure = self { return true }
        return false
    }
}

private func captureSection<Value: Sendable>(
    _ operation: @escaping @Sendable () async throws -> Value
) async -> SectionResult<Value> {
    do {
        return .success(try await operation())
    } catch {
        return .failure
    }
}
