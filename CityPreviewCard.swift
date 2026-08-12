import CoreLocation
import SwiftUI
import UIKit

enum CitySheetLevel: Equatable {
    case preview
    case expanded
}

struct CityPreviewCard: View {
    @Environment(AppState.self) private var appState
    @Environment(UserLocationManager.self) private var locationManager

    let city: City
    let level: CitySheetLevel
    let isVisited: Bool
    let onToggleVisited: () -> Void
    let onEssentialSelected: (EssentialInfo) -> Void
    let onExpandedContentHeightChange: (CGFloat) -> Void

    private var essentials: [EssentialInfo] {
        appState.essentials(in: city)
    }

    var body: some View {
        Group {
            if level == .expanded {
                ScrollView {
                    content
                }
                .scrollIndicators(.hidden)
            } else {
                content
            }
        }
        .foregroundStyle(.primary)
        .accessibilityElement(children: .contain)
        .accessibilityHint("Balayez horizontalement pour découvrir une autre ville")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.medium) {
            header
            facts

            if level == .expanded {
                essentialPreview
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, Theme.Spacing.large)
        .padding(.top, Theme.Spacing.small)
        .padding(.bottom, Theme.Spacing.large)
        .animation(Theme.Motion.standard, value: level)
        .background {
            GeometryReader { geometry in
                Color.clear
                    .onAppear {
                        reportExpandedHeight(geometry.size.height)
                    }
                    .onChange(of: geometry.size.height) { _, height in
                        reportExpandedHeight(height)
                    }
                    .onChange(of: level) { _, _ in
                        reportExpandedHeight(geometry.size.height)
                    }
            }
        }
    }

    private func reportExpandedHeight(_ height: CGFloat) {
        guard level == .expanded, height > 0 else { return }
        onExpandedContentHeightChange(height)
    }

    private var header: some View {
        HStack(spacing: Theme.Spacing.medium) {
            DestinationArtwork(style: city.artwork, height: 72, remoteImageURL: city.heroImageURL)
                .frame(width: 72)
                .clipShape(.rect(cornerRadius: Theme.Radius.small))

            VStack(alignment: .leading, spacing: 3) {
                Text(city.country.uppercased())
                    .font(.caption2.weight(.semibold))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                Text(city.tagline)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(level == .expanded ? 2 : 1)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if level == .expanded {
                Button {
                    onToggleVisited()
                } label: {
                    Image(systemName: isVisited ? "checkmark.circle.fill" : "checkmark.circle")
                        .font(.title3)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.plain)
                .foregroundStyle(
                    isVisited ? Theme.Colors.ink : Color(uiColor: .secondaryLabel)
                )
                .contentShape(.circle)
                .accessibilityLabel(isVisited ? "Retirer des villes visitées" : "Marquer comme déjà visitée")
            }
        }
    }

    private var facts: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.medium) {
            CityLocalTimeView(city: city, compact: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider().frame(height: 42)

            TravelEstimateView(city: city)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Theme.Spacing.medium)
        .padding(.vertical, 12)
        .background(Color(uiColor: .secondarySystemBackground), in: .rect(cornerRadius: Theme.Radius.medium))
    }

    private var essentialPreview: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.small) {
            HStack {
                Text("À savoir maintenant")
                    .font(.headline)
                Spacer()
                Label(city.weatherPlaceholder, systemImage: "sun.max")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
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
                            onEssentialSelected(essential)
                            Task { @MainActor in HapticFeedback.selectionChanged() }
                        } label: {
                            EssentialGlassCard(essential: essential)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular, in: .rect(cornerRadius: Theme.Radius.medium))
                        .accessibilityHint("Ouvre les informations et actions utiles")
                    }
                }
            }
        }
        .onAppear { HapticFeedback.prepareSelection() }
    }

}

private struct TravelEstimateView: View {
    @Environment(UserLocationManager.self) private var locationManager
    @Environment(\.openURL) private var openURL
    let city: City

    private var estimate: TravelEstimate? {
        CityTravelEstimator.fastest(from: locationManager.coordinate, to: city)
    }

    var body: some View {
        Group {
            if let estimate {
                VStack(alignment: .leading, spacing: 3) {
                    Label(estimate.mode.title, systemImage: estimate.mode.symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(estimate.durationText)
                        .font(.headline.monospacedDigit())
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Trajet le plus rapide, \(estimate.mode.title), \(estimate.durationText)")
            } else if locationManager.isLocating {
                VStack(alignment: .leading, spacing: 5) {
                    Label("Trajet", systemImage: "location")
                        .font(.caption.weight(.semibold))
                    ProgressView()
                        .controlSize(.small)
                }
                .foregroundStyle(.secondary)
            } else if locationManager.authorizationStatus == .denied {
                Button {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(url)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Label("Trajet", systemImage: "location.slash")
                            .font(.caption.weight(.semibold))
                        Text("Ouvrir Réglages")
                            .font(.caption.weight(.semibold))
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
                .controlSize(.small)
            } else if locationManager.authorizationStatus == .restricted {
                VStack(alignment: .leading, spacing: 3) {
                    Label("Trajet", systemImage: "location.slash")
                        .font(.caption.weight(.semibold))
                    Text("Position indisponible")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            } else {
                Button {
                    locationManager.requestLocation()
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Label("Trajet", systemImage: "location")
                            .font(.caption.weight(.semibold))
                        Text("Me localiser")
                            .font(.subheadline.weight(.semibold))
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
                .controlSize(.small)
                .accessibilityHint("Autorise la position pour estimer le trajet")
            }
        }
    }
}
