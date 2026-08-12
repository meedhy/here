import Foundation

enum ContentSourceType: String, Codable, CaseIterable, Sendable {
    case editorial, community, dynamic
}

struct Contributor: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let role: String
}

struct ContentSource: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let url: URL?
}

struct ContentMetadata: Codable, Hashable, Sendable {
    let sourceType: ContentSourceType
    let updatedAt: Date
    let verifiedAt: Date?
    let confidence: Double
    let contributor: Contributor?
    let source: ContentSource?

    nonisolated static let editorial = ContentMetadata(
        sourceType: .editorial,
        updatedAt: .now,
        verifiedAt: .now,
        confidence: 0.95,
        contributor: Contributor(id: UUID(), name: "Équipe éditoriale", role: "City editor"),
        source: nil
    )
}

struct RecommendationContext: Codable, Hashable, Sendable {
    var interests: Set<CityCategory.Kind> = []
    var availableMinutes: Int?
    var travelingWithChildren = false
    var currentHour: Int?
}
