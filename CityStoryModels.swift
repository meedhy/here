import Foundation

enum CityStoryType: String, Codable, CaseIterable, Sendable {
    case introduction
    case localTip
    case goodToKnow
    case anecdote
    case orientation
    case culture
    case warning
    case seasonal
    case today
}

struct StoryMapPoint: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let detail: String
    let coordinate: Coordinate
}

enum CityStoryActionDestination: String, Codable, Hashable, Sendable {
    case transportEssential
}

struct CityStoryAction: Codable, Hashable, Sendable {
    let title: String
    let destination: CityStoryActionDestination
}

struct ImageCredit: Codable, Hashable, Sendable {
    let author: String
    let license: String
    let sourceURL: URL?
    let licenseURL: URL?
    let lastVerifiedAt: Date?
}

struct CityStoryCard: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let cityID: UUID
    let type: CityStoryType
    let eyebrow: String
    let title: String
    let body: String
    let imageName: String?
    let imageURL: URL?
    let source: ContentSource?
    let sourceType: ContentSourceType
    let verifiedAt: Date?
    let priority: Int
    let action: CityStoryAction?
    let coordinates: [StoryMapPoint]
    let isDynamic: Bool
    var imageCredit: ImageCredit? = nil
}
