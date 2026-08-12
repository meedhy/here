import SwiftUI

struct WorldRegionFilterView: View {
    let cities: [City]
    let selectedContinent: WorldContinent?
    let selectedCountry: String?
    let onSelectContinent: (WorldContinent?) -> Void
    let onSelectCountry: (String?) -> Void

    private var continents: [WorldContinent] {
        let available = Set(cities.map(\.continent))
        return WorldContinent.allCases.filter(available.contains)
    }

    private var countries: [String] {
        guard let selectedContinent else { return [] }
        return Array(
            Set(
                cities
                    .filter { $0.continent == selectedContinent }
                    .map(\.country)
            )
        )
        .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Theme.Spacing.small) {
                continentMenu

                if selectedContinent != nil {
                    countryMenu
                        .transition(.move(edge: .leading).combined(with: .opacity))
                }

                if selectedContinent != nil || selectedCountry != nil {
                    Button {
                        onSelectContinent(nil)
                    } label: {
                        Image(systemName: "xmark")
                            .frame(width: 38, height: 38)
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel("Effacer les filtres géographiques")
                }
            }
        }
        .scrollIndicators(.hidden)
        .animation(Theme.Motion.quick, value: selectedContinent)
    }

    private var continentMenu: some View {
        Menu {
            Button("Tous les continents", systemImage: "globe") {
                onSelectContinent(nil)
            }

            ForEach(continents) { continent in
                Button(continent.title, systemImage: continent.symbol) {
                    onSelectContinent(continent)
                }
            }
        } label: {
            Label(
                selectedContinent?.title ?? "Continent",
                systemImage: selectedContinent?.symbol ?? "globe"
            )
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, Theme.Spacing.medium)
            .frame(height: 38)
        }
        .buttonStyle(.glass)
        .accessibilityLabel("Filtrer par continent")
    }

    private var countryMenu: some View {
        Menu {
            Button("Tous les pays", systemImage: "map") {
                onSelectCountry(nil)
            }

            ForEach(countries, id: \.self) { country in
                Button(country) {
                    onSelectCountry(country)
                }
            }
        } label: {
            Label(selectedCountry ?? "Pays", systemImage: "map")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, Theme.Spacing.medium)
                .frame(height: 38)
        }
        .buttonStyle(.glass)
        .accessibilityLabel("Filtrer par pays")
    }
}
