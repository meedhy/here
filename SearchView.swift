import SwiftUI

struct SearchView: View {
    @Environment(AppState.self) private var appState
    @State private var query = ""

    private var results: [City] {
        guard !query.isEmpty else { return appState.cities }
        return appState.cities.filter {
            $0.name.localizedCaseInsensitiveContains(query) || $0.country.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        List(results) { city in
            NavigationLink(value: city) {
                HStack(spacing: Theme.Spacing.medium) {
                    DestinationArtwork(style: city.artwork, height: 64, remoteImageURL: city.heroImageURL)
                        .frame(width: 64)
                        .clipShape(.rect(cornerRadius: Theme.Radius.small))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(city.name).font(.headline)
                        Text(city.country).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.Colors.canvas)
        .navigationTitle("Destination")
        .searchable(text: $query, placement: .automatic, prompt: "Où allez-vous ?")
        .navigationDestination(for: City.self) { CityDetailView(city: $0) }
        .overlay {
            if results.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .task { await appState.load() }
    }
}

#Preview { NavigationStack { SearchView() }.environment(AppState.preview) }
