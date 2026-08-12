import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class VisitedCitiesRepository {
    private let modelContext: ModelContext?
    private(set) var visitedCities: [VisitedCity] = []

    init(modelContext: ModelContext?) {
        self.modelContext = modelContext
        reload()
    }

    var count: Int { visitedCities.count }
    var cityIDs: Set<UUID> { Set(visitedCities.map(\.cityID)) }

    func isVisited(_ cityID: UUID) -> Bool {
        visitedCities.contains { $0.cityID == cityID }
    }

    func toggleVisited(_ cityID: UUID) {
        if let visit = visitedCities.first(where: { $0.cityID == cityID }) {
            if let modelContext {
                modelContext.delete(visit)
            } else {
                visitedCities.removeAll { $0.cityID == cityID }
            }
        } else {
            let visit = VisitedCity(cityID: cityID)
            if let modelContext {
                modelContext.insert(visit)
            } else {
                visitedCities.insert(visit, at: 0)
            }
        }
        persistAndReload()
    }

    func recordAnotherVisit(to cityID: UUID, note: String? = nil) {
        if let visit = visitedCities.first(where: { $0.cityID == cityID }) {
            visit.visitCount += 1
            visit.visitedAt = .now
            if let note { visit.note = note }
        } else {
            let visit = VisitedCity(cityID: cityID, note: note)
            if let modelContext {
                modelContext.insert(visit)
            } else {
                visitedCities.insert(visit, at: 0)
            }
        }
        persistAndReload()
    }

    private func persistAndReload() {
        guard let modelContext else { return }
        try? modelContext.save()
        reload()
    }

    private func reload() {
        guard let modelContext else { return }
        let descriptor = FetchDescriptor<VisitedCity>(
            sortBy: [SortDescriptor(\.visitedAt, order: .reverse)]
        )
        visitedCities = (try? modelContext.fetch(descriptor)) ?? []
    }

    static var preview: VisitedCitiesRepository {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try? ModelContainer(for: VisitedCity.self, configurations: configuration)
        return VisitedCitiesRepository(modelContext: container?.mainContext)
    }
}
