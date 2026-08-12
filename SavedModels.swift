import Foundation

enum SavedItemKind: String, Codable, Sendable {
    case city, place, route
}

struct SavedItem: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let kind: SavedItemKind
    let referenceID: UUID
    var cityID: UUID? = nil
    let savedAt: Date
}
