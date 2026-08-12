import SwiftUI

struct CityDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(VisitedCitiesRepository.self) private var visitedRepository
    @State private var selectedEssential: EssentialInfo?
    let city: City

    private var guide: CityGuide? { appState.guide(for: city) }
    private var cityRoutes: [WalkingRoute] { appState.routes(in: city) }
    private var storyCards: [CityStoryCard] { appState.stories(in: city) }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                hero
                AppLoadNotice()
                    .pageMargins()
                    .padding(.top, Theme.Spacing.medium)
                if let guide {
                    VStack(alignment: .leading, spacing: Theme.Spacing.section) {
                        essentialsPreview
                        categories(guide)
                        tips(guide)
                        neighborhoods(guide)
                        routesSection
                    }
                    .padding(.top, Theme.Spacing.large)
                    .padding(.bottom, Theme.Spacing.section)
                }
            }
        }
        .background(Theme.Colors.canvas)
        .ignoresSafeArea(edges: .top)
        .navigationTitle(city.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    toggleSaved()
                } label: {
                    Image(systemName: appState.isSaved(city.id) ? "bookmark.fill" : "bookmark")
                }
                .foregroundStyle(appState.isSaved(city.id) ? Theme.Colors.accent : Theme.Colors.ink)
                .accessibilityLabel(appState.isSaved(city.id) ? "Retirer des enregistrements" : "Enregistrer")

                Menu {
                    Button {
                        toggleVisited()
                    } label: {
                        Label(
                            visitedRepository.isVisited(city.id) ? "Retirer des villes visitées" : "Marquer comme déjà visitée",
                            systemImage: visitedRepository.isVisited(city.id) ? "checkmark.circle.fill" : "checkmark.circle"
                        )
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .foregroundStyle(Theme.Colors.ink)
                .accessibilityLabel("Plus d’actions pour \(city.name)")
            }
        }
        .sheet(item: $selectedEssential) { essential in
            EssentialDetailSheet(essential: essential, city: city)
                .presentationDetents([.medium, .large])
                .liquidGlassSheetChrome()
        }
        .task(id: city.id) {
            await appState.load()
            await appState.loadContent(for: city)
        }
    }

    private var hero: some View {
        Group {
            if storyCards.isEmpty {
                DestinationArtwork(style: city.artwork, height: 540, remoteImageURL: city.heroImageURL)
            } else {
                CityStoryHero(city: city, cards: storyCards)
            }
        }
    }

    private func categories(_ guide: CityGuide) -> some View {
        CityIntentHub(city: city, categories: guide.categories)
        .pageMargins()
    }

    private func tips(_ guide: CityGuide) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Briefing local")

            VStack(spacing: Theme.Spacing.small) {
                ForEach(Array(guide.tips.enumerated()), id: \.element.id) { index, tip in
                    LocalBriefingCard(
                        index: index,
                        tip: tip
                    )
                }
            }
        }
        .pageMargins()
    }

    private func neighborhoods(_ guide: CityGuide) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Quartiers à connaître")

            ScrollView(.horizontal) {
                LazyHStack(spacing: Theme.Spacing.small) {
                    ForEach(Array(guide.neighborhoods.enumerated()), id: \.element.id) { index, neighborhood in
                        NeighborhoodCard(
                            neighborhood: neighborhood,
                            index: index,
                            city: city,
                            imageURL: neighborhoodImageURL(at: index)
                        )
                        .containerRelativeFrame(.horizontal, count: 10, span: 8, spacing: Theme.Spacing.small)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
        }
        .pageMargins()
    }

    private var routesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            SectionHeader(title: "Parcourir la ville", subtitle: "Des itinéraires prêts à suivre dans Plans.")
            ForEach(cityRoutes) { route in
                NavigationLink { RouteDetailView(route: route) } label: {
                    RouteCard(route: route)
                }
                .buttonStyle(.plain)
            }
        }
        .pageMargins()
    }

    private func toggleVisited() {
        let wasVisited = visitedRepository.isVisited(city.id)
        visitedRepository.toggleVisited(city.id)
        if wasVisited {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.45)
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func toggleSaved() {
        appState.toggleSaved(city.id, kind: .city, cityID: city.id)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func neighborhoodImageURL(at index: Int) -> URL? {
        guard !storyCards.isEmpty else { return nil }
        return storyCards[index % storyCards.count].imageURL
    }

    private var essentialsPreview: some View {
        let essentials = appState.essentials(in: city)
        return VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeader(title: "Essentiels")
                NavigationLink { EssentialsView(city: city) } label: {
                    Label("Tout voir", systemImage: "arrow.right")
                        .font(.subheadline.weight(.semibold))
                }
            }

            GlassEffectContainer(spacing: Theme.Spacing.small) {
                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: Theme.Spacing.small),
                        count: 3
                    ),
                    spacing: Theme.Spacing.small
                ) {
                    ForEach(essentials.prefix(6)) { essential in
                        Button {
                            selectedEssential = essential
                            Task { @MainActor in HapticFeedback.selectionChanged() }
                        } label: {
                            EssentialGlassCard(essential: essential)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular, in: .rect(cornerRadius: Theme.Radius.medium))
                    }
                }
            }
        }
        .pageMargins()
        .onAppear { HapticFeedback.prepareSelection() }
    }
}

struct EssentialGlassCard: View {
    let essential: EssentialInfo

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            Image(systemName: essential.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.Colors.accent)

            Spacer(minLength: Theme.Spacing.small)

            Text(essential.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.Colors.ink)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
        .padding(Theme.Spacing.small)
    }
}

private struct LocalBriefingCard: View {
    let index: Int
    let tip: LocalTip

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.large) {
            Image(systemName: tip.symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.Colors.onAccent)
                .frame(width: 58, height: 58)
                .background(Theme.Colors.accent, in: .rect(cornerRadius: Theme.Radius.medium))

            VStack(alignment: .leading, spacing: Theme.Spacing.small) {
                Text("CONSEIL \(index + 1)")
                    .font(.caption2.weight(.semibold))
                    .tracking(1.1)
                    .foregroundStyle(Theme.Colors.accent)

                Text(tip.text)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.Colors.ink)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(Theme.Spacing.large)
        .cardSurface(radius: Theme.Radius.large)
    }
}

private struct NeighborhoodCard: View {
    let neighborhood: Neighborhood
    let index: Int
    let city: City
    let imageURL: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                DestinationArtwork(style: city.artwork, height: 156)

                if let imageURL {
                    AsyncImage(url: imageURL) { phase in
                        if case .success(let image) = phase {
                            image
                                .resizable()
                                .scaledToFill()
                        }
                    }
                }

                LinearGradient(
                    colors: [.clear, .black.opacity(0.72)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 5) {
                    Label("QUARTIER \(index + 1)", systemImage: neighborhood.symbol)
                        .font(.caption2.weight(.semibold))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.82))
                    Text(neighborhood.name)
                        .font(.title2.bold())
                        .fontWidth(.condensed)
                        .foregroundStyle(.white)
                }
                .padding(Theme.Spacing.medium)
            }
            .frame(height: 156)
            .clipped()

            Text(neighborhood.summary)
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.textSecondary)
                .lineSpacing(3)
                .padding(Theme.Spacing.medium)
                .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
        }
        .background(Theme.Colors.surface)
        .clipShape(.rect(cornerRadius: Theme.Radius.large))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.large)
                .stroke(Theme.Colors.border, lineWidth: 1)
        }
    }
}

#Preview {
    NavigationStack { CityDetailView(city: MockData.cities[0]) }
        .environment(AppState.preview)
        .environment(VisitedCitiesRepository.preview)
}
