import CoreLocation
import SwiftUI

struct WorldView: View {
    @Environment(AppState.self) private var appState
    @Environment(VisitedCitiesRepository.self) private var visitedRepository
    @Environment(UserLocationManager.self) private var locationManager

    private static let cityPeekDetent = PresentationDetent.height(260)

    @State private var selectedCity: City?
    @State private var previewCity: City?
    @State private var unavailablePlace: LocatedPlace?
    @State private var destinationCity: City?
    @State private var pendingDestinationCity: City?
    @State private var query = ""
    @State private var isSearchExpanded = false
    @State private var globeCameraCommand: GlobeCameraCommand?
    @State private var shouldFocusUserLocation = false
    @State private var shouldPresentUnavailableCity = false
    @State private var citySheetDetent: PresentationDetent = Self.cityPeekDetent
    @State private var cityExpandedHeight: CGFloat = 590
    @State private var selectedContinent: WorldContinent?
    @State private var selectedCountry: String?

    private var locatedCity: City? {
        guard let coordinate = locationManager.coordinate else { return nil }
        return availableCity(near: coordinate, named: locationManager.locatedPlace?.cityName)
    }

    private var filteredCities: [City] {
        appState.cities.filter { city in
            if let selectedCountry { return city.country == selectedCountry }
            if let selectedContinent { return city.continent == selectedContinent }
            return true
        }
    }

    var body: some View {
        ZStack {
            Theme.Colors.ink.ignoresSafeArea()

            GlobeView(
                cities: filteredCities,
                visitedCityIDs: visitedRepository.cityIDs,
                userCoordinate: locationManager.coordinate,
                locatedCityID: locatedCity?.id,
                cameraCommand: globeCameraCommand,
                selectedCity: $selectedCity,
                onSelectCity: presentCity
            )
            .ignoresSafeArea()

            worldLighting

            globeControls

            VStack(spacing: Theme.Spacing.medium) {
                header
                WorldRegionFilterView(
                    cities: appState.cities,
                    selectedContinent: selectedContinent,
                    selectedCountry: selectedCountry,
                    onSelectContinent: selectContinent,
                    onSelectCountry: selectCountry
                )
                AppLoadNotice()
                Spacer(minLength: 80)

                WorldSearchView(
                    cities: filteredCities,
                    visitedCityIDs: visitedRepository.cityIDs,
                    query: $query,
                    isExpanded: $isSearchExpanded,
                    onLocate: requestUserLocation
                ) { city in
                    presentCity(city)
                    UISelectionFeedbackGenerator().selectionChanged()
                }
            }
            .padding(.horizontal, Theme.Spacing.medium)
            .padding(.top, 10)
            .padding(.bottom, Theme.Spacing.medium)
        }
        .foregroundStyle(.white)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationDestination(item: $destinationCity) { city in
            CityDetailView(city: city)
                .toolbarVisibility(.visible, for: .navigationBar)
        }
        .sheet(item: $previewCity, onDismiss: {
            citySheetDetent = Self.cityPeekDetent
            if let city = pendingDestinationCity {
                pendingDestinationCity = nil
                Task { @MainActor in
                    await Task.yield()
                    destinationCity = city
                }
            }
        }) { city in
            CityDiscoverySheet(
                selectedCity: Binding(
                    get: { selectedCity ?? city },
                    set: { selectedCity = $0 }
                ),
                cities: filteredCities,
                level: citySheetLevel,
                isVisited: visitedRepository.isVisited,
                onDiscover: open,
                onToggleVisited: toggleVisited,
                onExpand: expandCitySheet,
                onPreferredHeightChange: updateCitySheetHeight,
                onCitySelected: { city in
                    selectedCity = city
                }
            )
            .presentationDetents(
                [Self.cityPeekDetent, cityExpandedDetent],
                selection: $citySheetDetent
            )
            .presentationBackgroundInteraction(.enabled(upThrough: Self.cityPeekDetent))
            .liquidGlassSheetChrome()
        }
        .sheet(item: $unavailablePlace) { place in
            UnavailableCitySheet(place: place)
                .presentationDetents([.medium])
                .liquidGlassSheetChrome()
        }
        .task {
            await appState.load()
#if DEBUG
            if let requestedCity = ProcessInfo.processInfo.environment["CITY_AUTO_OPEN_CITY"],
               let city = appState.cities.first(where: {
                   $0.name.localizedCaseInsensitiveCompare(requestedCity) == .orderedSame
               }) {
                selectedCity = city
                try? await Task.sleep(for: .milliseconds(500))
                destinationCity = city
            }
#endif
        }
        .animation(Theme.Motion.standard, value: selectedCity?.id)
        .onChange(of: locationManager.coordinate) { _, coordinate in
            guard shouldFocusUserLocation, let coordinate else { return }
            focusUserLocation(coordinate)
        }
        .onChange(of: locationManager.locatedPlace) { _, place in
            guard shouldPresentUnavailableCity, let place else { return }
            presentUnavailableCityIfNeeded(place)
        }
    }

    private var citySheetLevel: CitySheetLevel {
        if citySheetDetent == Self.cityPeekDetent { return .preview }
        return .expanded
    }

    private var cityExpandedDetent: PresentationDetent {
        .height(cityExpandedHeight)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.small) {
            VStack(alignment: .leading, spacing: 1) {
                Text("HERE & NOW")
                    .font(.headline.bold())
                    .fontWidth(.expanded)
                    .tracking(2.1)
                Text(headerSubtitle)
                    .font(.caption2.weight(.semibold))
                    .tracking(1.4)
                    .foregroundStyle(Theme.Colors.onDarkSecondary)
            }

            Spacer()

            NavigationLink {
                SavedView()
                    .toolbarVisibility(.visible, for: .navigationBar)
            } label: {
                Image(systemName: "bookmark")
                    .frame(width: 42, height: 42)
            }
            .buttonStyle(.glass)
            .accessibilityLabel("Enregistrés")

            NavigationLink {
                ProfileView()
                    .toolbarVisibility(.visible, for: .navigationBar)
            } label: {
                Image(systemName: "person.crop.circle")
                    .frame(width: 42, height: 42)
            }
            .buttonStyle(.glass)
            .accessibilityLabel("Profil")
        }
    }

    private var worldLighting: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.34), location: 0),
                .init(color: .clear, location: 0.2),
                .init(color: .clear, location: 0.72),
                .init(color: .black.opacity(0.5), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var headerSubtitle: String {
        if let selectedCity {
            return selectedCity.name.uppercased()
        }
        if let selectedCountry { return selectedCountry.uppercased() }
        if let selectedContinent { return selectedContinent.title.uppercased() }
        guard !appState.cities.isEmpty else { return "LE MONDE À VIVRE" }
        return "\(appState.cities.count) VILLES À VIVRE"
    }

    private func toggleVisited(_ city: City) {
        let wasVisited = visitedRepository.isVisited(city.id)
        visitedRepository.toggleVisited(city.id)
        if wasVisited {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.45)
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private var globeControls: some View {
        GlassEffectContainer(spacing: 8) {
            VStack(spacing: 8) {
                Button {
                    selectedCity = nil
                    previewCity = nil
                    selectedContinent = nil
                    selectedCountry = nil
                    query = ""
                    globeCameraCommand = GlobeCameraCommand(target: .world)
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.35)
                } label: {
                    Image(systemName: "globe")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.glass)
                .accessibilityLabel("Afficher le globe entier")
                .accessibilityHint("Dézoome pour voir le monde")

                Button(action: requestUserLocation) {
                    Group {
                        if locationManager.isLocating {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: locationManager.isAuthorized ? "location.fill" : "location")
                        }
                    }
                    .frame(width: 44, height: 44)
                }
                .buttonStyle(.glass)
                .accessibilityLabel("Ma position")
                .accessibilityHint("Demande votre accord puis recentre le globe")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        .padding(.trailing, Theme.Spacing.medium)
        .offset(y: -56)
    }

    private func requestUserLocation() {
        switch locationManager.authorizationStatus {
        case .notDetermined, .authorizedAlways, .authorizedWhenInUse:
            shouldFocusUserLocation = true
            shouldPresentUnavailableCity = true
            if let coordinate = locationManager.coordinate {
                focusUserLocation(coordinate)
            } else {
                locationManager.requestLocation()
            }
        case .denied, .restricted:
            shouldFocusUserLocation = false
            shouldPresentUnavailableCity = false
            previewCity = nil
            isSearchExpanded = true
        @unknown default:
            break
        }
    }

    private func open(_ city: City) {
        selectedCity = city
        pendingDestinationCity = city
        previewCity = nil
        Task { await appState.loadContent(for: city) }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.55)
    }

    private func presentCity(_ city: City) {
        pendingDestinationCity = nil
        unavailablePlace = nil
        citySheetDetent = Self.cityPeekDetent
        selectedCity = city
        previewCity = city
        Task { await appState.loadContent(for: city) }
    }

    private func selectContinent(_ continent: WorldContinent?) {
        selectedContinent = continent
        selectedCountry = nil
        selectedCity = nil
        previewCity = nil
        query = ""

        guard let continent else {
            globeCameraCommand = GlobeCameraCommand(target: .world)
            return
        }

        let coordinates = appState.cities
            .filter { $0.continent == continent }
            .map(\.coordinate)
        globeCameraCommand = GlobeCameraCommand(target: .continent(coordinates))
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func selectCountry(_ country: String?) {
        selectedCountry = country
        selectedCity = nil
        previewCity = nil
        query = ""

        let candidates = appState.cities.filter { city in
            if let country { return city.country == country }
            if let selectedContinent { return city.continent == selectedContinent }
            return true
        }
        globeCameraCommand = GlobeCameraCommand(target: .region(candidates.map(\.coordinate)))
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func expandCitySheet() {
        guard citySheetDetent == Self.cityPeekDetent else { return }
        withAnimation(Theme.Motion.standard) {
            citySheetDetent = cityExpandedDetent
        }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.35)
    }

    private func updateCitySheetHeight(_ contentHeight: CGFloat) {
        let preferredHeight = min(max(contentHeight, 480), 640)
        guard abs(preferredHeight - cityExpandedHeight) > 1 else { return }
        let isExpanded = citySheetDetent != Self.cityPeekDetent
        cityExpandedHeight = preferredHeight
        if isExpanded {
            citySheetDetent = .height(preferredHeight)
        }
    }

    private func focusUserLocation(_ coordinate: Coordinate) {
        shouldFocusUserLocation = false
        selectedCity = nil
        previewCity = nil
        query = ""
        isSearchExpanded = false
        globeCameraCommand = GlobeCameraCommand(target: .user(coordinate))

        if locatedCity != nil {
            shouldPresentUnavailableCity = false
            unavailablePlace = nil
        } else if let place = locationManager.locatedPlace {
            presentUnavailableCityIfNeeded(place)
        }
    }

    private func presentUnavailableCityIfNeeded(_ place: LocatedPlace) {
        guard shouldPresentUnavailableCity else { return }
        if availableCity(near: place.coordinate, named: place.cityName) != nil {
            shouldPresentUnavailableCity = false
            return
        }
        shouldPresentUnavailableCity = false
        unavailablePlace = place
    }

    private func availableCity(near coordinate: Coordinate, named localizedName: String?) -> City? {
        if let localizedName,
           let namedCity = appState.cities.first(where: {
               $0.name.compare(
                   localizedName,
                   options: [.caseInsensitive, .diacriticInsensitive],
                   range: nil,
                   locale: .current
               ) == .orderedSame
           }) {
            return namedCity
        }

        let userLocation = CLLocation(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
        )
        return appState.cities
            .map { city in
                let cityLocation = CLLocation(
                    latitude: city.coordinate.latitude,
                    longitude: city.coordinate.longitude
                )
                return (city, userLocation.distance(from: cityLocation))
            }
            .filter { $0.1 <= 80_000 }
            .min { $0.1 < $1.1 }?
            .0
    }
}

#Preview {
    NavigationStack { WorldView() }
        .environment(AppState.preview)
        .environment(VisitedCitiesRepository.preview)
        .environment(UserLocationManager.preview)
}
