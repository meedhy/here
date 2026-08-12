import SwiftUI

struct ExploreView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedCity: City?
    @State private var isShowingSearch = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.section) {
                ExplorePhotoHero(cities: appState.cities) {
                    isShowingSearch = true
                }

                Group {
                    if appState.isLoading {
                        LoadingCard()
                    } else {
                        destinations
                    }
                }
                .pageMargins()
            }
            .padding(.bottom, Theme.Spacing.section)
        }
        .background(Theme.Colors.canvas)
        .ignoresSafeArea(edges: .top)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationDestination(item: $selectedCity) { CityDetailView(city: $0) }
        .sheet(isPresented: $isShowingSearch) {
            NavigationStack {
                SearchView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Fermer", systemImage: "xmark") { isShowingSearch = false }
                        }
                    }
            }
            .liquidGlassSheetChrome()
        }
        .task { await appState.load() }
    }

    private var destinations: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Destinations populaires")
            ForEach(appState.cities) { city in
                Button {
                    selectedCity = city
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                } label: {
                    CityCard(city: city)
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel("\(city.name), \(city.country). \(city.tagline)")
            }
        }
    }
}

private struct ExplorePhotoHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var currentID: UUID?
    let cities: [City]
    let onSearch: () -> Void

    private var currentIndex: Int {
        guard let currentID, let index = cities.firstIndex(where: { $0.id == currentID }) else { return 0 }
        return index
    }

    var body: some View {
        ZStack {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(cities.prefix(4)) { city in
                        DestinationArtwork(style: city.artwork, height: 410, remoteImageURL: city.heroImageURL)
                            .containerRelativeFrame(.horizontal)
                            .id(city.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $currentID, anchor: .center)

            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.42), location: 0),
                    .init(color: .clear, location: 0.44),
                    .init(color: .black.opacity(0.58), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
                HStack(alignment: .firstTextBaseline) {
                    Text("HERE & NOW")
                        .font(.title2.bold())
                        .fontWidth(.expanded)
                        .tracking(2.4)
                    Spacer()
                    Text("\(currentIndex + 1) / \(max(1, min(4, cities.count)))")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .opacity(0.72)
                }

                HomeHeroProgress(count: min(4, cities.count), currentIndex: currentIndex)

                Spacer()

                Button(action: onSearch) {
                    HStack(spacing: Theme.Spacing.small) {
                        Image(systemName: "magnifyingglass")
                        Text("Où allez-vous ?")
                            .font(.body.weight(.semibold))
                        Spacer()
                    }
                    .padding(.horizontal, Theme.Spacing.medium)
                    .frame(height: 56)
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .background(Theme.Colors.darkPanel, in: .capsule)
                .overlay { Capsule().stroke(.white.opacity(0.16), lineWidth: 1) }
                .accessibilityHint("Ouvre la recherche de destinations")
            }
            .foregroundStyle(.white)
            .padding(.horizontal, Theme.Spacing.medium)
            .padding(.top, 72)
            .padding(.bottom, Theme.Spacing.large)
        }
        .frame(height: 410)
        .background(Theme.Colors.ink)
        .clipped()
        .onAppear { currentID = cities.first?.id }
        .onChange(of: cities.map(\.id)) { _, ids in
            if currentID == nil || !ids.contains(currentID!) { currentID = ids.first }
        }
        .task(id: cities.map(\.id)) {
            guard !reduceMotion, cities.count > 1 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                guard !Task.isCancelled else { return }
                let visibleCities = Array(cities.prefix(4))
                let nextIndex = (currentIndex + 1) % visibleCities.count
                withAnimation(Theme.Motion.standard) {
                    currentID = visibleCities[nextIndex].id
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}

private struct HomeHeroProgress: View {
    let count: Int
    let currentIndex: Int

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(index == currentIndex ? 0.96 : 0.34))
                    .frame(height: 2)
            }
        }
        .animation(Theme.Motion.quick, value: currentIndex)
        .accessibilityHidden(true)
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(Theme.Motion.quick, value: configuration.isPressed)
    }
}

#Preview { NavigationStack { ExploreView() }.environment(AppState.preview) }
