import SwiftUI

struct CityDiscoverySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedEssential: EssentialInfo?

    @Binding var selectedCity: City
    let cities: [City]
    let level: CitySheetLevel
    let isVisited: (UUID) -> Bool
    let onDiscover: (City) -> Void
    let onToggleVisited: (City) -> Void
    let onExpand: () -> Void
    let onPreferredHeightChange: (CGFloat) -> Void
    let onCitySelected: (City) -> Void

    var body: some View {
        NavigationStack {
            TabView(selection: selection) {
                ForEach(cities) { city in
                    CityPreviewCard(
                        city: city,
                        level: level,
                        isVisited: isVisited(city.id),
                        onToggleVisited: { onToggleVisited(city) },
                        onEssentialSelected: { selectedEssential = $0 },
                        onExpandedContentHeightChange: { height in
                            guard city.id == selectedCity.id else { return }
                            onPreferredHeightChange(height + 116)
                        }
                    )
                    .tag(city.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .simultaneousGesture(
                TapGesture().onEnded {
                    if level == .preview { onExpand() }
                }
            )
            .navigationTitle(selectedCity.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        onDiscover(selectedCity)
                    } label: {
                        Image(systemName: "eye")
                    }
                    .accessibilityLabel("Voir la fiche de \(selectedCity.name)")

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Fermer")
                }
            }
            .accessibilityLabel("Découverte de \(selectedCity.name)")
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if level == .expanded {
                discoverFooter
            }
        }
        .sheet(item: $selectedEssential) { essential in
            EssentialDetailSheet(essential: essential, city: selectedCity)
                .presentationDetents([.medium, .large])
                .liquidGlassSheetChrome()
        }
    }

    private var discoverFooter: some View {
        Button {
            onDiscover(selectedCity)
        } label: {
            HStack {
                Text("Découvrir la ville")
                Spacer()
                Image(systemName: "arrow.right")
            }
            .foregroundStyle(Theme.Colors.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .font(.subheadline.weight(.semibold))
        .accessibilityLabel("Découvrir \(selectedCity.name)")
        .padding(.horizontal, Theme.Spacing.large)
        .padding(.vertical, Theme.Spacing.small)
    }

    private var selection: Binding<UUID> {
        Binding(
            get: { selectedCity.id },
            set: { cityID in
                guard let city = cities.first(where: { $0.id == cityID }) else { return }
                selectedCity = city
                onCitySelected(city)
                UISelectionFeedbackGenerator().selectionChanged()
            }
        )
    }
}
