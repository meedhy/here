import SwiftUI

struct SavedView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            if appState.savedItems.isEmpty {
                ContentUnavailableView {
                    Label("Rien d’enregistré", systemImage: "bookmark")
                } description: {
                    Text("Gardez ici les villes, lieux et parcours auxquels vous voulez revenir.")
                }
            } else {
                List {
                    savedCities
                    savedPlaces
                    savedRoutes
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.Colors.canvas)
        .navigationTitle("Enregistrés")
        .task {
            await appState.load()
            await appState.loadSavedContent()
        }
    }

    @ViewBuilder private var savedCities: some View {
        let cities = appState.savedItems.filter { $0.kind == .city }.compactMap { appState.city(id: $0.referenceID) }
        if !cities.isEmpty {
            Section("Villes") {
                ForEach(cities) { city in
                    NavigationLink { CityDetailView(city: city) } label: {
                        Label { VStack(alignment: .leading) { Text(city.name); Text(city.country).font(.caption).foregroundStyle(Theme.Colors.textSecondary) } } icon: { Image(systemName: "building.2") }
                    }
                    .swipeActions { Button("Retirer", systemImage: "trash", role: .destructive) { appState.toggleSaved(city.id, kind: .city) } }
                }
            }
        }
    }

    @ViewBuilder private var savedPlaces: some View {
        let places = appState.savedItems.filter { $0.kind == .place }.compactMap { appState.place(id: $0.referenceID) }
        if !places.isEmpty {
            Section("Lieux") {
                ForEach(places) { place in
                    NavigationLink { PlaceDetailView(place: place) } label: {
                        Label { VStack(alignment: .leading) { Text(place.name); Text(place.neighborhood).font(.caption).foregroundStyle(Theme.Colors.textSecondary) } } icon: { Image(systemName: "mappin") }
                    }
                    .swipeActions { Button("Retirer", systemImage: "trash", role: .destructive) { appState.toggleSaved(place.id, kind: .place) } }
                }
            }
        }
    }

    @ViewBuilder private var savedRoutes: some View {
        let routes = appState.savedItems.filter { $0.kind == .route }.compactMap { appState.route(id: $0.referenceID) }
        if !routes.isEmpty {
            Section("Parcours") {
                ForEach(routes) { route in
                    NavigationLink { RouteDetailView(route: route) } label: {
                        Label { VStack(alignment: .leading) { Text(route.title); Text(route.durationText).font(.caption).foregroundStyle(Theme.Colors.textSecondary) } } icon: { Image(systemName: "point.bottomleft.forward.to.point.topright.scurvepath") }
                    }
                    .swipeActions { Button("Retirer", systemImage: "trash", role: .destructive) { appState.toggleSaved(route.id, kind: .route) } }
                }
            }
        }
    }
}

#Preview { NavigationStack { SavedView() }.environment(AppState.preview) }
