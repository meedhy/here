import CoreLocation
import SwiftUI
import UIKit

struct WorldSearchView: View {
    @Environment(UserLocationManager.self) private var locationManager
    @Environment(\.openURL) private var openURL

    let cities: [City]
    let visitedCityIDs: Set<UUID>
    @Binding var query: String
    @Binding var isExpanded: Bool
    let onLocate: () -> Void
    let onSelect: (City) -> Void

    @FocusState private var isFocused: Bool

    private var results: [City] {
        let cleanQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanQuery.isEmpty else { return cities }
        return cities.filter {
            $0.name.localizedCaseInsensitiveContains(cleanQuery)
                || $0.country.localizedCaseInsensitiveContains(cleanQuery)
        }
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.small) {
            if isExpanded {
                resultsPanel
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            HStack(spacing: Theme.Spacing.small) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.Colors.onDarkSecondary)
                TextField("Où allez-vous ?", text: $query)
                    .focused($isFocused)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.search)
                    .foregroundStyle(.white)
                    .onSubmit { selectFirstResult() }
                if isExpanded {
                    Button {
                        query = ""
                        isFocused = false
                        isExpanded = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.Colors.onDarkSecondary)
                    }
                    .accessibilityLabel("Fermer la recherche")
                }
            }
            .font(.body.weight(.semibold))
            .padding(.horizontal, Theme.Spacing.medium)
            .frame(height: 56)
            .glassEffect(.regular.tint(.black.opacity(0.28)).interactive(), in: .capsule)
            .contentShape(.capsule)
            .onTapGesture {
                isExpanded = true
                isFocused = true
            }
            .accessibilityHint("Recherchez parmi les \(cities.count) villes disponibles")
        }
        .animation(Theme.Motion.standard, value: isExpanded)
        .onChange(of: isFocused) { _, focused in
            if focused { isExpanded = true }
        }
    }

    private var resultsPanel: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                locationAccessRow

                Divider().overlay(.white.opacity(0.08)).padding(.leading, 34)

                ForEach(results) { city in
                    Button {
                        query = city.name
                        isFocused = false
                        isExpanded = false
                        onSelect(city)
                    } label: {
                        HStack(spacing: Theme.Spacing.small) {
                            Circle()
                                .fill(.white.opacity(0.72))
                                .frame(width: 8, height: 8)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(city.name).font(.headline)
                                Text(city.country).font(.caption).foregroundStyle(Theme.Colors.onDarkSecondary)
                            }
                            Spacer()
                            Image(systemName: "location.fill")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.onDarkSecondary)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, Theme.Spacing.medium)
                        .frame(minHeight: 54)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        "\(city.name), \(city.country)\(visitedCityIDs.contains(city.id) ? ", déjà visitée" : "")"
                    )

                    if city.id != results.last?.id {
                        Divider().overlay(.white.opacity(0.08)).padding(.leading, 34)
                    }
                }
            }
        }
        .frame(maxHeight: 330)
        .glassEffect(
            .regular.tint(.black.opacity(0.34)),
            in: .rect(cornerRadius: Theme.Radius.medium)
        )
        .overlay {
            if results.isEmpty {
                ContentUnavailableView.search(text: query)
                    .foregroundStyle(.white)
                    .frame(height: 150)
            }
        }
        .accessibilityLabel("Villes disponibles")
    }

    @ViewBuilder
    private var locationAccessRow: some View {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationButton(
                title: "Utiliser ma position",
                detail: "Pour me retrouver rapidement sur le globe",
                symbol: "location"
            ) {
                onLocate()
            }
        case .authorizedAlways, .authorizedWhenInUse:
            locationButton(
                title: "Ma position",
                detail: locationManager.coordinate == nil ? "Recherche en cours…" : "Recentrer le globe",
                symbol: "location.fill"
            ) {
                onLocate()
            }
        case .denied:
            locationButton(
                title: "Localisation désactivée",
                detail: "Autoriser dans Réglages",
                symbol: "location.slash"
            ) {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                openURL(url)
            }
        case .restricted:
            locationLabel(
                title: "Localisation indisponible",
                detail: "L’accès est limité sur cet appareil",
                symbol: "location.slash"
            )
        @unknown default:
            EmptyView()
        }
    }

    private func locationButton(
        title: String,
        detail: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            locationLabel(title: title, detail: detail, symbol: symbol)
        }
        .buttonStyle(.plain)
    }

    private func locationLabel(title: String, detail: String, symbol: String) -> some View {
        HStack(spacing: Theme.Spacing.small) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.Colors.accent)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(Theme.Colors.onDarkSecondary)
            }
            Spacer()
            if locationManager.isLocating {
                ProgressView().controlSize(.small).tint(.white)
            } else {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, Theme.Spacing.medium)
        .frame(minHeight: 58)
        .contentShape(.rect)
    }

    private func selectFirstResult() {
        guard let city = results.first else { return }
        query = city.name
        isFocused = false
        isExpanded = false
        onSelect(city)
    }
}
