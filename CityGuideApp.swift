import SwiftUI
import SwiftData

@main
struct CityGuideApp: App {
    @State private var appState = AppState.configured()
    @State private var visitedCitiesRepository: VisitedCitiesRepository
    @State private var userLocationManager = UserLocationManager()
    private let modelContainer: ModelContainer?
    private let storageWarning: String?

    init() {
        let container: ModelContainer?
        let warning: String?

        do {
            container = try ModelContainer(for: VisitedCity.self)
            warning = nil
        } catch {
            let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
            container = try? ModelContainer(for: VisitedCity.self, configurations: configuration)
            warning = "Les villes visitées seront conservées uniquement pendant cette session."
        }

        modelContainer = container
        storageWarning = warning
        _visitedCitiesRepository = State(
            initialValue: VisitedCitiesRepository(modelContext: container?.mainContext)
        )
    }

    var body: some Scene {
        WindowGroup {
            configuredRoot
        }
    }

    @ViewBuilder
    private var configuredRoot: some View {
        if let modelContainer {
            rootContent.modelContainer(modelContainer)
        } else {
            rootContent
        }
    }

    private var rootContent: some View {
        RootView(startupWarning: storageWarning)
            .environment(appState)
            .environment(visitedCitiesRepository)
            .environment(userLocationManager)
            .tint(Theme.Colors.accent)
            .preferredColorScheme(nil)
    }
}
