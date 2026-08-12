import SwiftUI

struct ExplorerSettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        List {
            Section {
                ForEach(appState.cities) { city in
                    if let guide = appState.guide(for: city) {
                        NavigationLink {
                            CityExplorerSettingsView(
                                city: city,
                                categories: guide.categories
                            )
                        } label: {
                            Label(city.name, systemImage: "location")
                        }
                    }
                }
            } footer: {
                Text("Choisissez une ville pour modifier l’ordre de ses accès Explorer.")
            }
        }
        .navigationTitle("Explorer")
        .task { await appState.load() }
    }
}

private struct CityExplorerSettingsView: View {
    @State private var customization: CityIntentCustomization
    @State private var editMode: EditMode = .active
    let city: City
    let categories: [CityCategory]

    init(city: City, categories: [CityCategory]) {
        self.city = city
        self.categories = categories
        _customization = State(initialValue: CityIntentCustomization(cityID: city.id))
    }

    private var visibleCategories: [CityCategory] {
        customization.ordered(categories).filter { $0.kind != .essentials }
    }

    var body: some View {
        List {
            Section {
                ForEach(visibleCategories) { category in
                    Label(category.kind.title, systemImage: category.kind.symbol)
                        .foregroundStyle(Theme.Colors.ink)
                }
                .onMove { source, destination in
                    withAnimation(Theme.Motion.standard) {
                        customization.move(visibleCategories, from: source, to: destination)
                    }
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                }
            } footer: {
                Text("Faites glisser les accès pour définir leur ordre sur la page ville.")
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle(city.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Réinitialiser", systemImage: "arrow.counterclockwise") {
                    withAnimation(Theme.Motion.standard) {
                        customization.reset()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack { ExplorerSettingsView() }
        .environment(AppState.preview)
}
