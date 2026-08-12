import Foundation

actor RemoteCityRepository: CityRepositoryProtocol, PlacesRepository, GuideRepository, CityStoryProvider {
    private let client: CityAPIClient
    private var cityMemory: [City] = []
    private var slugMemory: [UUID: String] = [:]
    private var placeMemory: [Place] = []
    private var routeMemory: [WalkingRoute] = []
    private var routeLoads: [UUID: Task<[WalkingRoute], Error>] = [:]

    init(baseURL: URL, apiKey: String? = nil, session: URLSession = .shared) {
        client = CityAPIClient(baseURL: baseURL, apiKey: apiKey, session: session)
    }

    func cities() async throws -> [City] {
        let envelope: APIEnvelope<[APICity]> = try await client.get("cities", maxAge: 60 * 60)
        slugMemory = Dictionary(uniqueKeysWithValues: envelope.data.map { ($0.id, $0.slug) })
        let cities = envelope.data.map(\.model)
        cityMemory = cities
        return cities
    }

    func city(id: UUID) async throws -> City? {
        try await ensureCities().first { $0.id == id }
    }

    func searchCities(query: String) async throws -> [City] {
        let available = try await ensureCities()
        guard !query.isEmpty else { return available }
        return available.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.country.localizedCaseInsensitiveContains(query)
        }
    }

    func places(in cityID: UUID) async throws -> [Place] {
        let city = try await requireCity(cityID)
        let envelope: APIEnvelope<[APIPlace]> = try await client.get("cities/\(city.slug)/places", maxAge: 15 * 60)
        let places = envelope.data.compactMap(\.model)
        placeMemory.removeAll { $0.cityID == cityID }
        placeMemory.append(contentsOf: places)
        return places
    }

    func place(id: UUID) async throws -> Place? {
        if let place = placeMemory.first(where: { $0.id == id }) { return place }
        for city in try await ensureCities() {
            if let place = try await places(in: city.id).first(where: { $0.id == id }) { return place }
        }
        return nil
    }

    func guide(for cityID: UUID) async throws -> CityGuide? {
        let city = try await requireCity(cityID)
        async let detailRequest: APIEnvelope<APICityDetail> = client.get(
            "cities/\(city.slug)",
            maxAge: 30 * 60
        )
        async let routesRequest = routes(for: cityID)
        let (detailEnvelope, cityRoutes) = try await (detailRequest, routesRequest)
        return detailEnvelope.data.guide(cityID: cityID, routeIDs: cityRoutes.map(\.id))
    }

    func routes(for cityID: UUID) async throws -> [WalkingRoute] {
        if let existing = routeLoads[cityID] {
            return try await existing.value
        }

        let city = try await requireCity(cityID)
        let task = Task { [client] in
            let envelope: APIEnvelope<[APIRoute]> = try await client.get(
                "cities/\(city.slug)/routes",
                maxAge: 30 * 60
            )
            return envelope.data.compactMap(\.model)
        }
        routeLoads[cityID] = task
        defer { routeLoads[cityID] = nil }

        let routes = try await task.value
        routeMemory.removeAll { $0.cityID == cityID }
        routeMemory.append(contentsOf: routes)
        return routes
    }

    func route(id: UUID) async throws -> WalkingRoute? {
        if let route = routeMemory.first(where: { $0.id == id }) { return route }
        for city in try await ensureCities() {
            if let route = try await routes(for: city.id).first(where: { $0.id == id }) { return route }
        }
        return nil
    }

    func essentials(for cityID: UUID) async throws -> [EssentialInfo] {
        let city = try await requireCity(cityID)
        let envelope: APIEnvelope<[APIEssential]> = try await client.get("cities/\(city.slug)/essentials", maxAge: 15 * 60)
        return envelope.data.compactMap(\.model)
    }

    func storyCards(for city: City, context: RecommendationContext) async throws -> [CityStoryCard] {
        let slug = try await slug(for: city.id)
        let envelope: APIEnvelope<[APIStoryCard]> = try await client.get("cities/\(slug)/story", maxAge: 30 * 60)
        return envelope.data.compactMap(\.model)
    }

    private func ensureCities() async throws -> [City] {
        cityMemory.isEmpty ? try await cities() : cityMemory
    }

    private func requireCity(_ id: UUID) async throws -> RemoteCityReference {
        let remoteCities = try await ensureCities()
        guard let city = remoteCities.first(where: { $0.id == id }),
              let slug = slugMemory[id] else {
            throw CityAPIError.cityNotFound
        }
        return RemoteCityReference(id: city.id, slug: slug)
    }

    private func slug(for id: UUID) async throws -> String {
        try await requireCity(id).slug
    }
}

private nonisolated struct RemoteCityReference: Sendable {
    let id: UUID
    let slug: String
}

private nonisolated struct CityAPIClient: Sendable {
    let baseURL: URL
    let apiKey: String?
    let session: URLSession
    let cache = CityAPICache()

    func get<Value: Decodable & Sendable>(_ path: String, maxAge: TimeInterval) async throws -> Value {
        let url = baseURL.appending(path: path)
        // Bump the namespace when the public payload gains user-visible fields.
        // This prevents an older on-device response from hiding newly published images.
        let cacheKey = "v3-geography|\(url.absoluteString)"
        if let cached = await cache.data(for: cacheKey, maxAge: maxAge) {
            if let decoded = try? decode(Value.self, from: cached) {
                return decoded
            }
        }

        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 20
            request.cachePolicy = .reloadRevalidatingCacheData
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            if let apiKey, !apiKey.isEmpty {
                request.setValue(apiKey, forHTTPHeaderField: "apikey")
            }
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw CityAPIError.invalidResponse }
            guard (200..<300).contains(http.statusCode) else {
                throw CityAPIError.httpStatus(http.statusCode)
            }
            let decoded = try decode(Value.self, from: data)
            await cache.store(data, for: cacheKey)
            return decoded
        } catch {
            if case CityAPIError.httpStatus(let status) = error,
               (400..<500).contains(status) {
                throw error
            }
            if let stale = await cache.staleData(for: cacheKey),
               let decoded = try? decode(Value.self, from: stale) {
                return decoded
            }
            throw error
        }
    }

    private func decode<Value: Decodable & Sendable>(_ type: Value.Type, from data: Data) throws -> Value {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(type, from: data)
    }
}

private actor CityAPICache {
    private struct Entry: Codable {
        let storedAt: Date
        let data: Data
    }

    private let directory: URL

    init() {
        let root = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        directory = root.appending(path: "HereAndNowAPI", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func data(for key: String, maxAge: TimeInterval) -> Data? {
        guard let entry = load(key), Date().timeIntervalSince(entry.storedAt) <= maxAge else { return nil }
        return entry.data
    }

    func staleData(for key: String) -> Data? {
        load(key)?.data
    }

    func store(_ data: Data, for key: String) {
        guard let encoded = try? JSONEncoder().encode(Entry(storedAt: .now, data: data)) else { return }
        try? encoded.write(to: fileURL(for: key), options: .atomic)
    }

    private func load(_ key: String) -> Entry? {
        guard let data = try? Data(contentsOf: fileURL(for: key)) else { return nil }
        return try? JSONDecoder().decode(Entry.self, from: data)
    }

    private func fileURL(for key: String) -> URL {
        let encoded = Data(key.utf8).base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "+", with: "-")
        return directory.appending(path: encoded).appendingPathExtension("cache")
    }
}

private nonisolated enum CityAPIError: Error, Sendable {
    case invalidResponse
    case httpStatus(Int)
    case cityNotFound
}

private nonisolated struct APIEnvelope<Value: Decodable & Sendable>: Decodable, Sendable {
    let data: Value
}

private nonisolated struct APICity: Decodable, Sendable {
    let id: UUID
    let slug: String
    let name: String
    let countryName: String
    let tagline: String?
    let overview: String?
    let artworkStyle: String
    let weatherPlaceholder: String?
    let coordinate: Coordinate
    let status: String
    let confidenceScore: Double
    let sourceReferences: [APISourceReference]
    let updatedAt: String?
    let timeZone: String?
    let continent: String?
    let heroImageUrl: URL?
    let heroImageSourceUrl: URL?
    let heroImageAuthor: String?
    let heroImageLicense: String?
    let heroImageLicenseUrl: URL?
    let heroImageLastVerifiedAt: String?

    var model: City {
        return City(
            id: id,
            slug: slug,
            name: name,
            country: countryName,
            tagline: tagline ?? "",
            overview: overview ?? "",
            artwork: ArtworkStyle(rawValue: artworkStyle) ?? .terracotta,
            coordinate: coordinate,
            weatherPlaceholder: weatherPlaceholder ?? "",
            timeZoneIdentifier: timeZone,
            continentIdentifier: continent,
            metadata: metadata(
                status: status,
                confidence: confidenceScore,
                generatedByAI: false,
                sources: sourceReferences,
                updatedAt: updatedAt
            ),
            heroImageURL: heroImageUrl,
            heroImageCredit: imageCredit(
                author: heroImageAuthor,
                license: heroImageLicense,
                sourceURL: heroImageSourceUrl,
                licenseURL: heroImageLicenseUrl,
                verifiedAt: heroImageLastVerifiedAt
            )
        )
    }
}

private nonisolated struct APICityDetail: Decodable, Sendable {
    let city: APICity
    let guides: [APIGuide]
    let neighborhoods: [APINeighborhood]

    func guide(cityID: UUID, routeIDs: [UUID]) -> CityGuide {
        let categories = guides.compactMap { $0.model(cityID: cityID) }
        let tips = guides.flatMap(\.goodToKnow).prefix(3).map {
            LocalTip(id: UUID(), text: $0, symbol: "checkmark.circle", metadata: .editorial)
        }
        return CityGuide(
            id: UUID(),
            cityID: cityID,
            categories: categories,
            neighborhoods: neighborhoods.map(\.model),
            tips: Array(tips),
            todayHighlights: [],
            routeIDs: routeIDs
        )
    }
}

private nonisolated struct APIGuide: Decodable, Sendable {
    let id: UUID
    let kind: String
    let intro: String?
    let bestAreas: [String]
    let goodToKnow: [String]
    let caution: String?
    let featuredRouteId: UUID?
    let placeIds: [UUID]
    let status: String
    let confidenceScore: Double
    let generatedByAi: Bool
    let sourceReferences: [APISourceReference]
    let updatedAt: String?

    func model(cityID: UUID) -> CityCategory? {
        guard let kind = CityCategory.Kind(rawValue: kind) else { return nil }
        return CityCategory(
            id: id,
            kind: kind,
            intro: intro ?? "",
            bestAreas: bestAreas,
            goodToKnow: goodToKnow,
            caution: caution,
            featuredRouteID: featuredRouteId,
            placeIDs: placeIds,
            metadata: metadata(
                status: status,
                confidence: confidenceScore,
                generatedByAI: generatedByAi,
                sources: sourceReferences,
                updatedAt: updatedAt
            )
        )
    }
}

private nonisolated struct APINeighborhood: Decodable, Sendable {
    let id: UUID
    let name: String
    let summary: String?
    let symbol: String?

    var model: Neighborhood {
        Neighborhood(id: id, name: name, summary: summary ?? "", symbol: symbol ?? "building.2")
    }
}

private nonisolated struct APIPlace: Decodable, Sendable {
    let id: UUID
    let cityId: UUID
    let name: String
    let primaryCategory: String
    let summary: String?
    let address: String?
    let coordinate: Coordinate?
    let openingHours: APIOpeningHours?
    let status: String
    let confidenceScore: Double
    let generatedByAi: Bool
    let sourceReferences: [APISourceReference]
    let updatedAt: String?

    var model: Place? {
        guard let coordinate else { return nil }
        return Place(
            id: id,
            cityID: cityId,
            name: name,
            category: placeCategory(primaryCategory),
            summary: summary ?? "",
            address: address ?? "",
            neighborhood: "",
            hours: openingHours?.raw ?? "Horaires à confirmer",
            coordinate: coordinate,
            artwork: artwork(primaryCategory),
            metadata: metadata(
                status: status,
                confidence: confidenceScore,
                generatedByAI: generatedByAi,
                sources: sourceReferences,
                updatedAt: updatedAt
            )
        )
    }
}

private nonisolated struct APIOpeningHours: Decodable, Sendable { let raw: String? }

private nonisolated struct APIEssential: Decodable, Sendable {
    let id: UUID
    let cityId: UUID
    let kind: String
    let title: String
    let detail: String
    let symbol: String
    let coordinate: Coordinate?
    let status: String
    let confidenceScore: Double
    let generatedByAi: Bool
    let sourceReferences: [APISourceReference]
    let updatedAt: String?
    let lastVerifiedAt: String?

    var model: EssentialInfo? {
        guard let kind = EssentialInfo.Kind(rawValue: kind) else { return nil }
        return EssentialInfo(
            id: id,
            cityID: cityId,
            kind: kind,
            title: title,
            detail: detail,
            symbol: symbol,
            coordinate: coordinate,
            metadata: metadata(
                status: status,
                confidence: confidenceScore,
                generatedByAI: generatedByAi,
                sources: sourceReferences,
                updatedAt: updatedAt,
                verifiedAt: lastVerifiedAt
            )
        )
    }
}

private nonisolated struct APIStoryCard: Decodable, Sendable {
    let id: UUID
    let cityId: UUID
    let storyType: String
    let eyebrow: String
    let title: String
    let body: String
    let imageUrl: URL?
    let imageSourceUrl: URL?
    let imageAuthor: String?
    let imageLicense: String?
    let imageLicenseUrl: URL?
    let imageRelevanceLabel: String?
    let imageLastVerifiedAt: String?
    let priority: Int
    let action: APIStoryAction?
    let coordinates: [APIStoryPoint]
    let status: String
    let generatedByAi: Bool
    let sourceReferences: [APISourceReference]
    let updatedAt: String?

    var model: CityStoryCard? {
        guard let type = CityStoryType(rawValue: storyType) else { return nil }
        let source = sourceReferences.first?.model
        return CityStoryCard(
            id: id,
            cityID: cityId,
            type: type,
            eyebrow: eyebrow,
            title: title,
            body: body,
            imageName: nil,
            imageURL: imageUrl,
            source: source,
            sourceType: generatedByAi ? .dynamic : .editorial,
            verifiedAt: status == "verified" ? parseDate(updatedAt) : nil,
            priority: priority,
            action: action?.model,
            coordinates: coordinates.map(\.model),
            isDynamic: generatedByAi,
            imageCredit: imageCredit(
                author: imageAuthor,
                license: imageLicense,
                sourceURL: imageSourceUrl,
                licenseURL: imageLicenseUrl,
                verifiedAt: imageLastVerifiedAt
            )
        )
    }
}

private nonisolated struct APIStoryAction: Decodable, Sendable {
    let title: String
    let destination: String
    var model: CityStoryAction? {
        guard let destination = CityStoryActionDestination(rawValue: destination) else { return nil }
        return CityStoryAction(title: title, destination: destination)
    }
}

private nonisolated struct APIStoryPoint: Decodable, Sendable {
    let id: UUID
    let name: String
    let detail: String
    let coordinate: Coordinate
    var model: StoryMapPoint { StoryMapPoint(id: id, name: name, detail: detail, coordinate: coordinate) }
}

private nonisolated struct APIRoute: Decodable, Sendable {
    let id: UUID
    let cityId: UUID
    let title: String
    let subtitle: String?
    let durationMinutes: Int
    let distanceKm: Double
    let stops: [APIRouteStop]
    let status: String
    let confidenceScore: Double
    let generatedByAi: Bool
    let sourceReferences: [APISourceReference]
    let updatedAt: String?

    var model: WalkingRoute? {
        WalkingRoute(
            id: id,
            cityID: cityId,
            title: title,
            subtitle: subtitle ?? "",
            durationMinutes: durationMinutes,
            distanceKilometers: distanceKm,
            stops: stops.compactMap(\.model),
            metadata: metadata(
                status: status,
                confidence: confidenceScore,
                generatedByAI: generatedByAi,
                sources: sourceReferences,
                updatedAt: updatedAt
            )
        )
    }
}

private nonisolated struct APIRouteStop: Decodable, Sendable {
    let id: UUID
    let placeId: UUID?
    let name: String
    let note: String?
    let coordinate: Coordinate?
    var model: RouteStop? {
        guard let coordinate else { return nil }
        return RouteStop(id: id, placeID: placeId, name: name, note: note ?? "", coordinate: coordinate)
    }
}

private nonisolated struct APISourceReference: Decodable, Sendable {
    let provider: String?
    let label: String?
    let sourceUrl: URL?
    let attribution: String?
    let attributionText: String?
    let license: String?
    let licenseCode: String?

    var model: ContentSource {
        ContentSource(
            id: UUID(),
            name: attributionText ?? attribution ?? label ?? provider ?? "Source externe",
            url: sourceUrl
        )
    }
}

private nonisolated func metadata(
    status: String,
    confidence: Double,
    generatedByAI: Bool,
    sources: [APISourceReference],
    updatedAt: String?,
    verifiedAt: String? = nil
) -> ContentMetadata {
    let sourceType: ContentSourceType = generatedByAI
        ? .dynamic
        : sources.contains { ["openstreetmap", "google_places", "foursquare"].contains($0.provider ?? "") }
            ? .dynamic
            : .editorial
    return ContentMetadata(
        sourceType: sourceType,
        updatedAt: parseDate(updatedAt) ?? .now,
        verifiedAt: parseDate(verifiedAt) ?? (status == "verified" ? parseDate(updatedAt) : nil),
        confidence: confidence,
        contributor: nil,
        source: sources.first?.model
    )
}

private nonisolated func parseDate(_ value: String?) -> Date? {
    guard let value else { return nil }
    return ISO8601DateFormatter().date(from: value)
}

private nonisolated func placeCategory(_ value: String) -> Place.Category {
    switch value {
    case "restaurant": .food
    case "cafe": .cafe
    case "museum": .museum
    case "park": .garden
    case "shopping": .shop
    case "bar", "nightlife": .nightlife
    case "culture", "landmark": .landmark
    default: .landmark
    }
}

private nonisolated func artwork(_ value: String) -> ArtworkStyle {
    switch value {
    case "park": .emerald
    case "museum", "culture": .blue
    case "bar", "nightlife": .violet
    case "restaurant", "cafe": .gold
    case "shopping": .coral
    default: .terracotta
    }
}

private nonisolated func imageCredit(
    author: String?,
    license: String?,
    sourceURL: URL?,
    licenseURL: URL?,
    verifiedAt: String?
) -> ImageCredit? {
    guard let author, !author.isEmpty, let license, !license.isEmpty else { return nil }
    return ImageCredit(
        author: author,
        license: license,
        sourceURL: sourceURL,
        licenseURL: licenseURL,
        lastVerifiedAt: parseDate(verifiedAt)
    )
}
