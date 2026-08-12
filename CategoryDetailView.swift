import SwiftUI

struct CategoryDetailView: View {
    @Environment(AppState.self) private var appState
    let city: City
    let category: CityCategory

    private var featuredPlaces: [Place] { category.placeIDs.compactMap(appState.place(id:)) }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.section) {
                intro
                areas
                knowledge
                if let routeID = category.featuredRouteID, let route = appState.route(id: routeID) { routeSection(route) }
                stops
                if let caution = category.caution { cautionSection(caution) }
                map
            }
            .pageMargins()
            .padding(.bottom, Theme.Spacing.section)
        }
        .background(Theme.Colors.canvas)
        .navigationTitle(category.kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            Image(systemName: category.kind.symbol)
                .font(.system(size: 42))
                .foregroundStyle(Theme.Colors.accent)
            Text("\(category.kind.title) \(city.name)")
                .font(.largeTitle.bold())
            Text(category.intro)
                .font(.title3)
                .foregroundStyle(Theme.Colors.textSecondary)
                .lineSpacing(4)
        }
        .padding(.top, Theme.Spacing.large)
    }

    private var areas: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Les bons quartiers")
            FlowLayout {
                ForEach(category.bestAreas, id: \.self) { TagView(text: $0) }
            }
        }
    }

    private var knowledge: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            SectionHeader(title: "Bon à savoir")
            ForEach(category.goodToKnow, id: \.self) { text in
                Label {
                    Text(text).font(.subheadline)
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.Colors.moss)
                }
                .padding(.vertical, 5)
            }
        }
    }

    private func routeSection(_ route: WalkingRoute) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Le parcours recommandé")
            NavigationLink { RouteDetailView(route: route) } label: { RouteCard(route: route) }.buttonStyle(.plain)
        }
    }

    private var stops: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Les arrêts qui valent le détour")
            ForEach(featuredPlaces) { place in
                NavigationLink { PlaceDetailView(place: place) } label: { PlaceCard(place: place) }.buttonStyle(.plain)
            }
        }
    }

    private func cautionSection(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            Label("À garder en tête", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(Theme.Colors.accent)
            Text(text).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary)
        }
        .padding(Theme.Spacing.large)
        .cardSurface(radius: Theme.Radius.large)
    }

    private var map: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Sur la carte", subtitle: "Seulement les lieux qui donnent du sens à ce guide.")
            MapPreview(coordinates: featuredPlaces.map(\.coordinate))
                .frame(height: 300)
                .clipShape(.rect(cornerRadius: Theme.Radius.large))
        }
    }
}

#Preview { NavigationStack { CategoryDetailView(city: MockData.cities[0], category: MockData.guides[0].categories[0]) }.environment(AppState.preview) }
